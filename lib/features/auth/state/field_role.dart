import '../models/auth_models.dart';

/// The field-leader interfaces of the mobile app.
enum FieldLeaderRole { sectorGm, regionSupervisor, campManager, amir }

/// Picks the field-leader interface for a signed-in user from their role
/// grants, the most senior first (lowest level). Role names are tenant data;
/// the backend's defaults are "Sector GM" and "Region Supervisor"
/// (`DefaultRoles` in HAJJ-CC-BE). "Camp Manager" (camp scope) and "Amir"
/// (tent scope) open their own screens. Returns null for any other role.
FieldLeaderRole? fieldLeaderRoleOf(UserProfile user) {
  final grants = [...user.roles]..sort((a, b) => a.level.compareTo(b.level));
  for (final grant in grants) {
    final role = fieldLeaderRoleNamed(grant.roleName, grant.scopeType);
    if (role != null) return role;
  }
  return null;
}

/// The interface for one role as the backend names it.
FieldLeaderRole? fieldLeaderRoleNamed(String roleName, String scopeType) {
  final name = roleName.trim().toLowerCase();
  final scope = scopeType.trim().toLowerCase();
  if (name == 'sector gm' || (name.contains('gm') && scope == 'sector')) {
    return FieldLeaderRole.sectorGm;
  }
  if (name == 'region supervisor' ||
      (name.contains('supervisor') && scope == 'region')) {
    return FieldLeaderRole.regionSupervisor;
  }
  if (name == 'camp manager' || (name.contains('manager') && scope == 'camp')) {
    return FieldLeaderRole.campManager;
  }
  if (name == 'amir' || name.contains('amir')) return FieldLeaderRole.amir;
  return null;
}
