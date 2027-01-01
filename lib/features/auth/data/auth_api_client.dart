import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import '../models/auth_models.dart';
import 'token_store.dart';

class AuthApiClient {
  AuthApiClient({
    required this.config,
    required this.tokenStore,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  final AppConfig config;
  final TokenStore tokenStore;
  final http.Client _http;

  Future<TokensResponse>? _refreshInFlight;

  /// The last profile as the backend wrote it.
  Map<String, dynamic>? profileJson;

  String _buildDeviceName() {
    if (kIsWeb) return 'EMAAR Mobile (Web)';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'EMAAR Mobile (Android)';
      case TargetPlatform.iOS:
        return 'EMAAR Mobile (iOS)';
      case TargetPlatform.windows:
        return 'EMAAR Mobile (Windows)';
      case TargetPlatform.macOS:
        return 'EMAAR Mobile (macOS)';
      case TargetPlatform.linux:
        return 'EMAAR Mobile (Linux)';
      case TargetPlatform.fuchsia:
        return 'EMAAR Mobile (Fuchsia)';
    }
  }

  int? _parseRetryAfter(String? headerValue) {
    if (headerValue == null || headerValue.trim().isEmpty) return null;
    final seconds = int.tryParse(headerValue.trim());
    if (seconds != null && seconds > 0) {
      return seconds;
    }
    return null;
  }

  Future<Map<String, dynamic>?> _rawRequest(
    String path, {
    required String method,
    Map<String, dynamic>? body,
    Uint8List? bytes,
    String? accessToken,
  }) async {
    final uri = Uri.parse('${config.apiBaseUrl}$path');
    final headers = <String, String>{
      'Accept': 'application/json',
      'X-Tenant': config.tenantSlug,
      if (body != null) 'Content-Type': 'application/json',
      if (bytes != null) 'Content-Type': 'application/octet-stream',
      if (accessToken != null && accessToken.isNotEmpty)
        'Authorization': 'Bearer $accessToken',
    };

    http.Response response;
    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      if (bytes != null) request.bodyBytes = bytes;
      response = await _http
          .send(request)
          .then(http.Response.fromStream)
          .timeout(
            bytes == null ? config.requestTimeout : config.uploadTimeout,
          );
    } on TimeoutException {
      throw const AuthApiError(
        code: AuthErrorCode.timeout,
        message: 'Request timed out.',
        statusCode: 0,
      );
    } catch (_) {
      throw const AuthApiError(
        code: AuthErrorCode.networkError,
        message: 'Unable to reach authentication server.',
        statusCode: 0,
      );
    }

    if (response.statusCode == 204) {
      return null;
    }

    Map<String, dynamic>? parsed;
    final contentType = response.headers['content-type'] ?? '';
    if (contentType.contains('application/json') && response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          parsed = decoded;
        }
      } catch (_) {
        parsed = null;
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final rawCode = parsed?['code'] as String?;
      final message =
          parsed?['message'] as String? ??
          'Request failed (${response.statusCode}).';
      final rawFields = parsed?['fields'];
      Map<String, String>? fields;
      if (rawFields is Map) {
        fields = rawFields.map(
          (key, value) => MapEntry(key.toString(), value.toString()),
        );
      }

      throw AuthApiError(
        code: AuthErrorCode.fromBackend(rawCode, response.statusCode),
        message: message,
        statusCode: response.statusCode,
        retryAfterSeconds: _parseRetryAfter(response.headers['retry-after']),
        fields: fields,
      );
    }

    return parsed;
  }

  void assertAuthorizedProfile(UserProfile profile) {
    if (profile.tenant.slug.trim().toLowerCase() != config.tenantSlug) {
      throw const AuthApiError(
        code: AuthErrorCode.tenantMismatch,
        message: 'Account does not belong to the configured tenant.',
        statusCode: 403,
      );
    }

    if (config.requiredProfile.isNotEmpty) {
      final hasRequiredRole = profile.roles.any(
        (grant) =>
            grant.roleName.trim().toUpperCase() == config.requiredProfile,
      );
      if (!hasRequiredRole) {
        throw AuthApiError(
          code: AuthErrorCode.profileNotAuthorized,
          message:
              'Only the ${config.requiredProfile} profile is permitted to access this workspace.',
          statusCode: 403,
        );
      }
    }
  }

  /// Refreshes the session using a single-flight lock to avoid refresh token
  /// rotation races when multiple requests fail with 401 concurrently.
  Future<TokensResponse> refreshSessionTokens() {
    final existing = _refreshInFlight;
    if (existing != null) return existing;

    final completer = Completer<TokensResponse>();
    _refreshInFlight = completer.future;

    () async {
      try {
        final refreshToken = await tokenStore.getRefreshToken();
        if (refreshToken == null || refreshToken.isEmpty) {
          throw const AuthApiError(
            code: AuthErrorCode.invalidRefreshToken,
            message: 'No refresh token available.',
            statusCode: 401,
          );
        }

        final rememberDevice = tokenStore.isRemembered;
        final data = await _rawRequest(
          '/api/v1/auth/refresh',
          method: 'POST',
          body: {'refresh_token': refreshToken},
        );
        final tokens = TokensResponse.fromJson(data ?? const {});
        await tokenStore.saveSession(
          accessToken: tokens.accessToken,
          accessExpiresAt: tokens.accessExpiresAt,
          refreshToken: tokens.refreshToken,
          rememberDevice: rememberDevice,
        );
        completer.complete(tokens);
      } catch (err, st) {
        // Without a connection the session is still good.
        if (err is! AuthApiError || err.endsSession) await tokenStore.clear();
        completer.completeError(err, st);
      } finally {
        _refreshInFlight = null;
      }
    }();

    return completer.future;
  }

  /// Calls the API as the signed-in user, with a JSON [body] or with [bytes]
  /// as they are.
  Future<Map<String, dynamic>?> send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Uint8List? bytes,
  }) => _authenticatedRequest(path, method: method, body: body, bytes: bytes);

  /// Puts a file where the API said it may go. Our own token stays here.
  Future<void> upload(
    Uri uri,
    Uint8List bytes,
    Map<String, String> headers,
  ) async {
    http.Response response;
    try {
      response = await _http
          .put(uri, headers: headers, body: bytes)
          .timeout(config.uploadTimeout);
    } catch (_) {
      throw const AuthApiError(
        code: AuthErrorCode.networkError,
        message: 'Unable to reach the file storage.',
        statusCode: 0,
      );
    }
    if (response.statusCode >= 300) {
      throw AuthApiError(
        code: AuthErrorCode.unknownError,
        message: 'Upload failed (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
  }

  Future<Map<String, dynamic>?> _authenticatedRequest(
    String path, {
    required String method,
    Map<String, dynamic>? body,
    Uint8List? bytes,
  }) async {
    var token = tokenStore.accessToken;
    if (token == null || token.isEmpty) {
      final refreshed = await refreshSessionTokens();
      token = refreshed.accessToken;
    }

    try {
      return await _rawRequest(
        path,
        method: method,
        body: body,
        bytes: bytes,
        accessToken: token,
      );
    } on AuthApiError catch (err) {
      final hasRefresh = await tokenStore.getRefreshToken();
      if (err.statusCode == 401 &&
          (err.code == AuthErrorCode.invalidToken ||
              err.code == AuthErrorCode.tokenStale) &&
          hasRefresh != null &&
          hasRefresh.isNotEmpty) {
        final refreshed = await refreshSessionTokens();
        return _rawRequest(
          path,
          method: method,
          body: body,
          bytes: bytes,
          accessToken: refreshed.accessToken,
        );
      }
      rethrow;
    }
  }

  Future<LoginResult> login({
    required String identifier,
    required String password,
    required bool rememberDevice,
  }) async {
    final tokenJson = await _rawRequest(
      '/api/v1/auth/login',
      method: 'POST',
      body: {
        'identifier': identifier.trim(),
        'password': password,
        'remember_device': rememberDevice,
        'device_name': _buildDeviceName(),
      },
    );
    final tokens = TokensResponse.fromJson(tokenJson ?? const {});

    await tokenStore.saveSession(
      accessToken: tokens.accessToken,
      accessExpiresAt: tokens.accessExpiresAt,
      refreshToken: tokens.refreshToken,
      rememberDevice: rememberDevice,
    );

    try {
      final profileJson = await _rawRequest(
        '/api/v1/me',
        method: 'GET',
        accessToken: tokens.accessToken,
      );
      final profile = UserProfile.fromJson(profileJson ?? const {});
      assertAuthorizedProfile(profile);
      this.profileJson = profileJson;
      return LoginResult(tokens: tokens, profile: profile);
    } catch (_) {
      // Immediately revoke server session if profile/tenant verification fails.
      try {
        await _rawRequest(
          '/api/v1/auth/logout',
          method: 'POST',
          accessToken: tokens.accessToken,
        );
      } catch (_) {}
      await tokenStore.clear();
      rethrow;
    }
  }

  Future<UserProfile> fetchProfile() async {
    final profileJson = await _authenticatedRequest(
      '/api/v1/me',
      method: 'GET',
    );
    final profile = UserProfile.fromJson(profileJson ?? const {});
    assertAuthorizedProfile(profile);
    this.profileJson = profileJson;
    return profile;
  }

  /// Whether the backend can send a mail for a forgotten password.
  Future<bool> canResetPassword() async =>
      (await _rawRequest(
        '/api/v1/auth/options',
        method: 'GET',
      ))?['password_reset'] ==
      true;

  /// Asks for a mail with a link to a new password. The backend never says
  /// whether there is such an account.
  Future<void> forgotPassword(String identifier) => _rawRequest(
    '/api/v1/auth/password/forgot',
    method: 'POST',
    body: {'identifier': identifier.trim()},
  );

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _authenticatedRequest(
      '/api/v1/auth/password/change',
      method: 'POST',
      body: {'current_password': currentPassword, 'new_password': newPassword},
    );
  }

  Future<void> logout() async {
    final token = tokenStore.accessToken;
    try {
      if (token != null && token.isNotEmpty) {
        await _rawRequest(
          '/api/v1/auth/logout',
          method: 'POST',
          accessToken: token,
        );
      }
    } catch (_) {
      // Best-effort revocation; local session must always clear.
    } finally {
      await tokenStore.clear();
    }
  }

  Future<void> logoutAll() async {
    final token = tokenStore.accessToken;
    try {
      if (token != null && token.isNotEmpty) {
        await _rawRequest(
          '/api/v1/auth/logout-all',
          method: 'POST',
          accessToken: token,
        );
      }
    } catch (_) {
      // Best-effort revocation; local session must always clear.
    } finally {
      await tokenStore.clear();
    }
  }

  void dispose() {
    _http.close();
  }
}
