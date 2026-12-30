enum AuthErrorCode {
  invalidCredentials('invalid_credentials'),
  invalidToken('invalid_token'),
  invalidRefreshToken('invalid_refresh_token'),
  tokenStale('token_stale'),
  passwordChangeRequired('password_change_required'),
  passwordInvalid('password_invalid'),
  currentPasswordIncorrect('current_password_incorrect'),
  rateLimited('rate_limited'),
  profileNotAuthorized('profile_not_authorized'),
  tenantMismatch('tenant_mismatch'),
  networkError('network_error'),
  timeout('timeout'),
  unknownError('unknown_error');

  const AuthErrorCode(this.wireCode);

  final String wireCode;

  static AuthErrorCode fromBackend(String? rawCode, int statusCode) {
    if (statusCode == 429) return AuthErrorCode.rateLimited;
    if (rawCode != null) {
      for (final value in AuthErrorCode.values) {
        if (value.wireCode == rawCode) {
          return value;
        }
      }
    }
    if (statusCode == 401) return AuthErrorCode.invalidToken;
    return AuthErrorCode.unknownError;
  }
}

class AuthApiError implements Exception {
  const AuthApiError({
    required this.code,
    required this.message,
    required this.statusCode,
    this.retryAfterSeconds,
    this.fields,
  });

  final AuthErrorCode code;
  final String message;
  final int statusCode;
  final int? retryAfterSeconds;
  final Map<String, String>? fields;

  /// Whether the backend refused the session itself, unlike a lost connection
  /// or a busy server.
  bool get endsSession =>
      code == AuthErrorCode.invalidRefreshToken ||
      statusCode >= 400 && statusCode < 500 && statusCode != 429;

  @override
  String toString() =>
      'AuthApiError($code, status=$statusCode, message=$message)';
}

class TokensResponse {
  const TokensResponse({
    required this.accessToken,
    required this.tokenType,
    required this.accessExpiresAt,
    required this.refreshToken,
    required this.refreshExpiresAt,
    required this.passwordChangeRequired,
  });

  final String accessToken;
  final String tokenType;
  final DateTime accessExpiresAt;
  final String refreshToken;
  final DateTime refreshExpiresAt;
  final bool passwordChangeRequired;

  factory TokensResponse.fromJson(Map<String, dynamic> json) {
    return TokensResponse(
      accessToken: json['access_token'] as String? ?? '',
      tokenType: json['token_type'] as String? ?? 'Bearer',
      accessExpiresAt: DateTime.parse(json['access_expires_at'] as String),
      refreshToken: json['refresh_token'] as String? ?? '',
      refreshExpiresAt: DateTime.parse(json['refresh_expires_at'] as String),
      passwordChangeRequired:
          json['password_change_required'] as bool? ?? false,
    );
  }
}

class TenantInfo {
  const TenantInfo({required this.slug, required this.name});

  final String slug;
  final String name;

  factory TenantInfo.fromJson(Map<String, dynamic> json) {
    return TenantInfo(
      slug: json['slug'] as String? ?? '',
      name: json['name'] as String? ?? '',
    );
  }
}

class RoleGrant {
  const RoleGrant({
    required this.id,
    required this.roleId,
    required this.roleName,
    required this.level,
    required this.scopeType,
    this.scopeId,
    this.sectorId,
    this.regionId,
    this.campId,
    this.tentId,
  });

  final String id;
  final String roleId;
  final String roleName;
  final int level;
  final String scopeType;
  final String? scopeId;
  final String? sectorId;
  final String? regionId;
  final String? campId;
  final String? tentId;

  factory RoleGrant.fromJson(Map<String, dynamic> json) {
    return RoleGrant(
      id: json['id'] as String? ?? '',
      roleId: json['role_id'] as String? ?? '',
      roleName: json['role_name'] as String? ?? '',
      level: (json['level'] as num?)?.toInt() ?? 0,
      scopeType: json['scope_type'] as String? ?? '',
      scopeId: json['scope_id'] as String?,
      sectorId: json['sector_id'] as String?,
      regionId: json['region_id'] as String?,
      campId: json['camp_id'] as String?,
      tentId: json['tent_id'] as String?,
    );
  }
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.status,
    required this.passwordChangeRequired,
    required this.scopeVersion,
    required this.tenant,
    required this.roles,
    required this.permissions,
    this.email,
    this.phone,
  });

  final String id;
  final String? email;
  final String? phone;
  final String fullName;
  final String status;
  final bool passwordChangeRequired;
  final int scopeVersion;
  final TenantInfo tenant;
  final List<RoleGrant> roles;
  final List<String> permissions;

  String get primaryIdentifier => email ?? phone ?? id;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'] as List<dynamic>? ?? const [];
    final rawPerms = json['permissions'] as List<dynamic>? ?? const [];
    return UserProfile(
      id: json['id'] as String? ?? '',
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      fullName: json['full_name'] as String? ?? '',
      status: json['status'] as String? ?? '',
      passwordChangeRequired:
          json['password_change_required'] as bool? ?? false,
      scopeVersion: (json['scope_version'] as num?)?.toInt() ?? 0,
      tenant: TenantInfo.fromJson(
        (json['tenant'] as Map<String, dynamic>?) ?? const <String, dynamic>{},
      ),
      roles: rawRoles
          .whereType<Map<String, dynamic>>()
          .map(RoleGrant.fromJson)
          .toList(growable: false),
      permissions: rawPerms.map((e) => e.toString()).toList(growable: false),
    );
  }
}

class LoginResult {
  const LoginResult({required this.tokens, required this.profile});

  final TokensResponse tokens;
  final UserProfile profile;
}
