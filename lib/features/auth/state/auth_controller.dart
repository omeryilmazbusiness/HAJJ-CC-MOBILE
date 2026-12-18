import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/auth_api_client.dart';
import '../models/auth_models.dart';

enum AuthPhase {
  initializing,
  unauthenticated,
  passwordChangeRequired,
  authenticated,
}

class AuthController extends ChangeNotifier {
  AuthController({required this.apiClient});

  final AuthApiClient apiClient;

  AuthPhase _phase = AuthPhase.initializing;
  UserProfile? _user;
  Timer? _refreshTimer;
  bool _disposed = false;

  AuthPhase get phase => _phase;
  UserProfile? get user => _user;

  Future<void> initialize() async {
    final refreshToken = await apiClient.tokenStore.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      _setState(AuthPhase.unauthenticated, null);
      return;
    }

    try {
      final tokens = await apiClient.refreshSessionTokens();
      final profile = await apiClient.fetchProfile();
      if (_disposed) return;

      final nextPhase =
          tokens.passwordChangeRequired || profile.passwordChangeRequired
              ? AuthPhase.passwordChangeRequired
              : AuthPhase.authenticated;
      _setState(nextPhase, profile);
      _scheduleSilentRefresh();
    } catch (_) {
      await apiClient.tokenStore.clear();
      if (_disposed) return;
      _setState(AuthPhase.unauthenticated, null);
    }
  }

  Future<void> login({
    required String identifier,
    required String password,
    required bool rememberDevice,
  }) async {
    final result = await apiClient.login(
      identifier: identifier,
      password: password,
      rememberDevice: rememberDevice,
    );
    if (_disposed) return;

    final nextPhase = result.tokens.passwordChangeRequired ||
            result.profile.passwordChangeRequired
        ? AuthPhase.passwordChangeRequired
        : AuthPhase.authenticated;
    _setState(nextPhase, result.profile);
    _scheduleSilentRefresh();
  }

  Future<void> completePasswordChange({
    required String currentPassword,
    required String newPassword,
  }) async {
    await apiClient.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );

    final identifier = _user?.email ?? _user?.phone ?? '';
    if (identifier.isEmpty) {
      await logout();
      return;
    }

    final result = await apiClient.login(
      identifier: identifier,
      password: newPassword,
      rememberDevice: apiClient.tokenStore.isRemembered,
    );
    if (_disposed) return;

    _setState(AuthPhase.authenticated, result.profile);
    _scheduleSilentRefresh();
  }

  Future<void> logout() async {
    _cancelRefreshTimer();
    try {
      await apiClient.logout();
    } finally {
      if (!_disposed) {
        _setState(AuthPhase.unauthenticated, null);
      }
    }
  }

  Future<void> logoutAll() async {
    _cancelRefreshTimer();
    try {
      await apiClient.logoutAll();
    } finally {
      if (!_disposed) {
        _setState(AuthPhase.unauthenticated, null);
      }
    }
  }

  void _scheduleSilentRefresh() {
    _cancelRefreshTimer();
    final expiresAt = apiClient.tokenStore.accessExpiresAt;
    if (expiresAt == null) return;

    final now = DateTime.now().toUtc();
    final rawDelay =
        expiresAt.toUtc().difference(now) - apiClient.config.refreshLeadTime;
    final delay =
        rawDelay < const Duration(seconds: 5) ? const Duration(seconds: 5) : rawDelay;

    _refreshTimer = Timer(delay, () async {
      try {
        await apiClient.refreshSessionTokens();
        if (!_disposed) {
          _scheduleSilentRefresh();
        }
      } catch (_) {
        _cancelRefreshTimer();
        if (!_disposed) {
          _setState(AuthPhase.unauthenticated, null);
        }
      }
    });
  }

  void _cancelRefreshTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  void _setState(AuthPhase phase, UserProfile? user) {
    _phase = phase;
    _user = user;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelRefreshTimer();
    super.dispose();
  }
}

/// Offline mock [AuthController] for Sector GM preview mode.
/// Performs zero backend HTTP requests while supporting full sign-out / sign-in flow.
class MockGmAuthController extends AuthController {
  MockGmAuthController({required super.apiClient}) {
    _user = _mockGmUser;
    _phase = AuthPhase.authenticated;
  }

  static const UserProfile _mockGmUser = UserProfile(
    id: 'gm-arafat-1',
    email: 'faisal.alharbi@emaar.sa',
    phone: '+966 50 400 2001',
    fullName: 'Faisal Al-Harbi',
    status: 'active',
    passwordChangeRequired: false,
    scopeVersion: 1,
    tenant: TenantInfo(slug: 'emaar', name: 'EMAAR'),
    roles: [
      RoleGrant(
        id: 'role-assign-gm-1',
        roleId: 'role-sector-gm',
        roleName: 'Sector GM',
        level: 2,
        scopeType: 'sector',
        scopeId: 'arafat',
      ),
    ],
    permissions: [
      'task.read.subtree',
      'task.verify',
      'task.submit_test',
      'qms.issue.read.subtree',
      'qms.issue.manage',
      'media.upload',
      'checklist.submit',
    ],
  );

  @override
  Future<void> initialize() async {
    if (_disposed) return;
    _setState(AuthPhase.authenticated, _mockGmUser);
  }

  @override
  Future<void> login({
    required String identifier,
    required String password,
    required bool rememberDevice,
  }) async {
    if (_disposed) return;
    _setState(AuthPhase.authenticated, _mockGmUser);
  }

  @override
  Future<void> logout() async {
    if (_disposed) return;
    _setState(AuthPhase.unauthenticated, null);
  }

  @override
  Future<void> logoutAll() async {
    if (_disposed) return;
    _setState(AuthPhase.unauthenticated, null);
  }
}
