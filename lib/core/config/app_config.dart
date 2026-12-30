import 'package:flutter/foundation.dart';

/// Runtime configuration for the HAJJ 360 mobile client.
///
/// Values can be overridden at build/run time via `--dart-define`:
/// ```
/// flutter run \
///   --dart-define=API_BASE_URL=http://10.0.2.2:8090 \
///   --dart-define=TENANT_SLUG=emaar \
///   --dart-define=REQUIRED_PROFILE=GPM
/// ```
///
/// `--dart-define=MOCK_AUTH=true` skips the backend entirely: the login screen
/// offers the offline demo accounts on sample data.
class AppConfig {
  const AppConfig({
    required this.apiBaseUrl,
    required this.tenantSlug,
    required this.requiredProfile,
    this.useMockAuth = false,
    this.requestTimeout = const Duration(seconds: 15),
    this.uploadTimeout = const Duration(minutes: 2),
    this.refreshLeadTime = const Duration(seconds: 60),
  });

  final String apiBaseUrl;
  final String tenantSlug;
  final String requiredProfile;

  /// Sign in with offline demo accounts instead of the backend.
  final bool useMockAuth;
  final Duration requestTimeout;

  /// For photos and videos on a slow network.
  final Duration uploadTimeout;
  final Duration refreshLeadTime;

  static const String _envApiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _envTenantSlug = String.fromEnvironment(
    'TENANT_SLUG',
    defaultValue: 'emaar',
  );
  static const bool _envMockAuth = bool.fromEnvironment('MOCK_AUTH');
  static const String _envRequiredProfile = String.fromEnvironment(
    'REQUIRED_PROFILE',
    defaultValue: '',
  );

  static String _resolveDefaultBaseUrl() {
    if (_envApiBaseUrl.trim().isNotEmpty) {
      return _envApiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8090';
    }
    return 'http://localhost:8090';
  }

  factory AppConfig.fromEnvironment() {
    return AppConfig(
      apiBaseUrl: _resolveDefaultBaseUrl(),
      tenantSlug: _envTenantSlug.trim().toLowerCase(),
      requiredProfile: _envRequiredProfile.trim().toUpperCase(),
      useMockAuth: _envMockAuth,
    );
  }
}
