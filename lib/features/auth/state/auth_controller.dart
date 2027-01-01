import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/phone/phone.dart';
import '../../field/models/permissions.dart';
import '../data/auth_api_client.dart';
import '../models/auth_models.dart';

enum AuthPhase {
  initializing,
  unauthenticated,
  passwordChangeRequired,
  authenticated,
}

class AuthController extends ChangeNotifier {
  AuthController({required this.apiClient, this.phone});

  final AuthApiClient apiClient;

  /// Where the profile stays, so that the app opens without a connection.
  final Phone? phone;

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
    } catch (err) {
      // Without a connection the next start tries again.
      if (err is! AuthApiError || err.endsSession) {
        await apiClient.tokenStore.clear();
        await _forget();
      } else if (await _kept() case final user?) {
        if (!_disposed) _setState(AuthPhase.authenticated, user);
        return;
      }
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

    final nextPhase =
        result.tokens.passwordChangeRequired ||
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

  static const _profileKey = 'me';

  Future<UserProfile?> _kept() async {
    try {
      final kept = await phone?.read(_profileKey);
      if (kept == null) return null;
      return UserProfile.fromJson(
        jsonDecode(kept.json) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  /// Takes what was read off the phone, and its notifications. What still
  /// waits to be sent stays for the next time this person signs in.
  Future<void> _forget() async {
    final p = phone;
    if (p == null) return;
    try {
      await p.remove(_profileKey);
      for (final k in ['data:', 'world:']) {
        for (final key in await p.keys(k)) {
          await p.remove(key);
        }
      }
      await p.unsubscribe();
    } catch (_) {
      // Nothing was kept.
    }
  }

  Future<void> logout() async {
    _cancelRefreshTimer();
    await _forget();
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
    await _forget();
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
    final delay = rawDelay < const Duration(seconds: 5)
        ? const Duration(seconds: 5)
        : rawDelay;

    _refreshTimer = Timer(delay, () async {
      try {
        await apiClient.refreshSessionTokens();
        if (!_disposed) {
          _scheduleSilentRefresh();
        }
      } catch (err) {
        _cancelRefreshTimer();
        if (_disposed) return;
        if (err is AuthApiError && !err.endsSession) {
          _scheduleSilentRefresh();
        } else {
          unawaited(_forget());
          _setState(AuthPhase.unauthenticated, null);
        }
      }
    });
  }

  /// The backend no longer accepts the session.
  void sessionLost() {
    _cancelRefreshTimer();
    if (_disposed || _phase == AuthPhase.unauthenticated) return;
    unawaited(_forget());
    _setState(AuthPhase.unauthenticated, null);
  }

  void _cancelRefreshTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  void _setState(AuthPhase phase, UserProfile? user) {
    _phase = phase;
    _user = user;
    final json = apiClient.profileJson;
    if (phase == AuthPhase.authenticated &&
        json != null &&
        json['id'] == user?.id &&
        apiClient.tokenStore.isRemembered) {
      phone?.write(_profileKey, jsonEncode(json)).ignore();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelRefreshTimer();
    super.dispose();
  }
}

/// The demo accounts available in offline mock mode.
enum MockDemoRole { sectorGm, regionSupervisor, campManager, amir }

/// Offline mock [AuthController] for the field-leader preview mode
/// (Sector GM, Region Supervisor, Camp Manager or Amir).
/// Performs zero backend HTTP requests while supporting full sign-out / sign-in flow.
///
/// Starts on the login screen (signed out) unless [startSignedIn] is true,
/// so a mock build never opens straight into the app; tests pass
/// `startSignedIn: true` to land on the demo account's interface.
class MockGmAuthController extends AuthController {
  MockGmAuthController({
    required super.apiClient,
    MockDemoRole initialRole = MockDemoRole.sectorGm,
    bool startSignedIn = false,
  }) : _demoRole = initialRole,
       _startSignedIn = startSignedIn {
    _user = startSignedIn ? _userFor(initialRole) : null;
    _phase = startSignedIn
        ? AuthPhase.authenticated
        : AuthPhase.unauthenticated;
  }

  MockDemoRole _demoRole;
  final bool _startSignedIn;

  /// Which demo account is signed in (or was last signed in).
  MockDemoRole get demoRole => _demoRole;

  static UserProfile _userFor(MockDemoRole role) => switch (role) {
    MockDemoRole.sectorGm => _mockGmUser,
    MockDemoRole.regionSupervisor => _mockSupervisorUser,
    MockDemoRole.campManager => _mockCampManagerUser,
    MockDemoRole.amir => _mockAmirUser,
  };

  /// Picks the demo account from what was typed: anything naming the
  /// supervisor ("omar", "khalifa", "supervisor") signs in as the Region
  /// Supervisor, the camp manager ("ibrahim", "kaya", "camp", "manager") as
  /// the Camp Manager, the Amir ("khaled", "nasser", "amir") as the Amir,
  /// everything else as the Sector GM.
  static MockDemoRole roleForIdentifier(String identifier) {
    final id = identifier.trim().toLowerCase();
    const supervisorHints = ['omar', 'khalifa', 'supervisor'];
    const campManagerHints = ['ibrahim', 'kaya', 'camp', 'manager'];
    const amirHints = ['khaled', 'nasser', 'amir'];
    if (supervisorHints.any(id.contains)) return MockDemoRole.regionSupervisor;
    if (amirHints.any(id.contains)) return MockDemoRole.amir;
    if (campManagerHints.any(id.contains)) return MockDemoRole.campManager;
    return MockDemoRole.sectorGm;
  }

  /// Signs straight in as one of the demo accounts.
  void loginAs(MockDemoRole role) {
    if (_disposed) return;
    _demoRole = role;
    _setState(AuthPhase.authenticated, _userFor(role));
  }

  static const UserProfile _mockSupervisorUser = UserProfile(
    id: 'sup-iraq-1',
    email: 'omar.khalifa@emaar.sa',
    phone: '+966 12 555 0102',
    fullName: 'Omar Khalifa',
    status: 'active',
    passwordChangeRequired: false,
    scopeVersion: 1,
    tenant: TenantInfo(slug: 'emaar', name: 'EMAAR'),
    roles: [
      RoleGrant(
        id: 'role-assign-sup-1',
        roleId: 'role-region-supervisor',
        roleName: 'Region Supervisor',
        level: 30,
        scopeType: 'region',
        scopeId: 'iraq',
      ),
    ],
    permissions: Permission.supervisor,
  );

  static const UserProfile _mockCampManagerUser = UserProfile(
    id: 'cm-camp3-1',
    email: 'ibrahim.kaya@emaar.sa',
    phone: '+966 12 555 0101',
    fullName: 'Ibrahim Kaya',
    status: 'active',
    passwordChangeRequired: false,
    scopeVersion: 1,
    tenant: TenantInfo(slug: 'emaar', name: 'EMAAR'),
    roles: [
      RoleGrant(
        id: 'role-assign-cm-1',
        roleId: 'role-camp-manager',
        roleName: 'Camp Manager',
        level: 40,
        scopeType: 'camp',
        scopeId: 'camp-3',
      ),
    ],
    permissions: Permission.campManager,
  );

  static const UserProfile _mockAmirUser = UserProfile(
    id: 'amir-camp3-c-1',
    email: 'khaled.nasser@emaar.sa',
    phone: '+966 12 555 0103',
    fullName: 'Khaled Nasser',
    status: 'active',
    passwordChangeRequired: false,
    scopeVersion: 1,
    tenant: TenantInfo(slug: 'emaar', name: 'EMAAR'),
    roles: [
      RoleGrant(
        id: 'role-assign-amir-1',
        roleId: 'role-amir',
        roleName: 'Amir',
        level: 50,
        scopeType: 'block',
        scopeId: 'camp-3-block-c',
      ),
    ],
    permissions: Permission.amir,
  );

  static const UserProfile _mockGmUser = UserProfile(
    id: 'gm-arafat-1',
    email: 'faisal.alharbi@emaar.sa',
    phone: '+966 12 555 0104',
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
        level: 20,
        scopeType: 'sector',
        scopeId: 'arafat',
      ),
    ],
    permissions: Permission.gm,
  );

  @override
  Future<void> initialize() async {
    if (_disposed) return;
    if (_startSignedIn) {
      _setState(AuthPhase.authenticated, _userFor(_demoRole));
    } else {
      _setState(AuthPhase.unauthenticated, null);
    }
  }

  @override
  Future<void> login({
    required String identifier,
    required String password,
    required bool rememberDevice,
  }) async {
    loginAs(roleForIdentifier(identifier));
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
