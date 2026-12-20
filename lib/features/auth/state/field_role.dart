import '../models/auth_models.dart';

/// The field-leader interfaces of the mobile app.
enum FieldLeaderRole { sectorGm, regionSupervisor }

/// Picks the field-leader interface for a signed-in user from their role
/// grants, the most senior first (lowest level). Role names are tenant data;
/// the backend's defaults are "Sector GM" and "Region Supervisor"
/// (`DefaultRoles` in HAJJ-CC-BE). Returns null for any other role.
FieldLeaderRole? fieldLeaderRoleOf(UserProfile user) {
  final grants = [...user.roles]..sort((a, b) => a.level.compareTo(b.level));
  for (final grant in grants) {
    final name = grant.roleName.trim().toLowerCase();
    final scope = grant.scopeType.trim().toLowerCase();
    if (name == 'sector gm' || (name.contains('gm') && scope == 'sector')) {
      return FieldLeaderRole.sectorGm;
    }
    if (name == 'region supervisor' ||
        (name.contains('supervisor') && scope == 'region')) {
      return FieldLeaderRole.regionSupervisor;
    }
  }
  return null;
}
