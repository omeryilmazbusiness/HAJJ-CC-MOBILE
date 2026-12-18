import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstracts secure storage of session tokens so tests can use an in-memory store.
abstract class TokenStore {
  String? get accessToken;
  DateTime? get accessExpiresAt;
  bool get isRemembered;

  Future<String?> getRefreshToken();

  Future<void> saveSession({
    required String accessToken,
    required DateTime accessExpiresAt,
    required String refreshToken,
    required bool rememberDevice,
  });

  Future<void> clear();
}

/// Keeps the short-lived access token strictly in memory and persists the
/// refresh token in platform secure storage only when `rememberDevice` is true.
class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const String _refreshTokenKey = 'hajj_cc_refresh_token';
  static const String _rememberedKey = 'hajj_cc_remember_device';

  final FlutterSecureStorage _storage;

  String? _accessToken;
  DateTime? _accessExpiresAt;
  String? _memoryRefreshToken;
  bool _remembered = false;

  @override
  String? get accessToken => _accessToken;

  @override
  DateTime? get accessExpiresAt => _accessExpiresAt;

  @override
  bool get isRemembered => _remembered;

  @override
  Future<String?> getRefreshToken() async {
    if (_memoryRefreshToken != null && _memoryRefreshToken!.isNotEmpty) {
      return _memoryRefreshToken;
    }
    try {
      final stored = await _storage.read(key: _refreshTokenKey);
      if (stored != null && stored.isNotEmpty) {
        _memoryRefreshToken = stored;
        final rememberedFlag = await _storage.read(key: _rememberedKey);
        _remembered = rememberedFlag == 'true';
        return stored;
      }
    } catch (_) {
      // Fallback gracefully if secure storage is unavailable on a platform.
    }
    return null;
  }

  @override
  Future<void> saveSession({
    required String accessToken,
    required DateTime accessExpiresAt,
    required String refreshToken,
    required bool rememberDevice,
  }) async {
    _accessToken = accessToken;
    _accessExpiresAt = accessExpiresAt;
    _memoryRefreshToken = refreshToken;
    _remembered = rememberDevice;

    try {
      if (rememberDevice) {
        await _storage.write(key: _refreshTokenKey, value: refreshToken);
        await _storage.write(key: _rememberedKey, value: 'true');
      } else {
        await _storage.delete(key: _refreshTokenKey);
        await _storage.delete(key: _rememberedKey);
      }
    } catch (_) {
      // Session remains active in memory even if secure storage write fails.
    }
  }

  @override
  Future<void> clear() async {
    _accessToken = null;
    _accessExpiresAt = null;
    _memoryRefreshToken = null;
    _remembered = false;
    try {
      await _storage.delete(key: _refreshTokenKey);
      await _storage.delete(key: _rememberedKey);
    } catch (_) {
      // Best-effort cleanup.
    }
  }
}

class MemoryTokenStore implements TokenStore {
  String? _accessToken;
  DateTime? _accessExpiresAt;
  String? _refreshToken;
  bool _remembered = false;

  @override
  String? get accessToken => _accessToken;

  @override
  DateTime? get accessExpiresAt => _accessExpiresAt;

  @override
  bool get isRemembered => _remembered;

  @override
  Future<String?> getRefreshToken() async => _refreshToken;

  @override
  Future<void> saveSession({
    required String accessToken,
    required DateTime accessExpiresAt,
    required String refreshToken,
    required bool rememberDevice,
  }) async {
    _accessToken = accessToken;
    _accessExpiresAt = accessExpiresAt;
    _refreshToken = refreshToken;
    _remembered = rememberDevice;
  }

  @override
  Future<void> clear() async {
    _accessToken = null;
    _accessExpiresAt = null;
    _refreshToken = null;
    _remembered = false;
  }
}
