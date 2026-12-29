import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../i18n/gm_strings.dart';
import '../../models/gm_models.dart';
import '../../state/gm_controller.dart';
import '../widgets/gm_call.dart';
import '../widgets/gm_motion.dart';
import '../widgets/gm_scaffold_bg.dart';

class GmTeamTab extends StatefulWidget {
  const GmTeamTab({
    super.key,
    required this.controller,
    required this.localeController,
    required this.onOpenAnnouncements,
    required this.onOpenMember,
  });

  final GmController controller;
  final LocaleController localeController;
  final VoidCallback onOpenAnnouncements;
  final ValueChanged<GmTeamMember> onOpenMember;

  @override
  State<GmTeamTab> createState() => _GmTeamTabState();
}

class _GmTeamTabState extends State<GmTeamTab> {
  final TextEditingController _searchController = TextEditingController();
  GmTeamRole? _roleFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<GmTeamMember> _filtered(GmStrings s) {
    final q = _searchController.text.trim().toLowerCase();
    return widget.controller.team.where((m) {
      if (_roleFilter != null && m.role != _roleFilter) return false;
      if (q.isEmpty) return true;
      final roleStr = s.roleSingle(m.role).toLowerCase();
      return m.name.toLowerCase().contains(q) ||
          m.assignmentLabel.toLowerCase().contains(q) ||
          roleStr.contains(q);
    }).toList();
  }

  void _call(BuildContext context, String name, String phone) {
    final s = GmStrings.of(widget.localeController.locale);
    gmCall(context, s, name, phone);
  }

  @override
  Widget build(BuildContext context) {
    final s = GmStrings.of(widget.localeController.locale);
    final members = _filtered(s);
    final viewer = widget.controller.viewer;
    final hasSupervisors =
        widget.controller.team.any((m) => m.role == GmTeamRole.supervisor);
    final hasCampManagers =
        widget.controller.team.any((m) => m.role == GmTeamRole.campManager);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 128),
      children: gmStagger([
        GmTopBar(
          localeController: widget.localeController,
          unreadAnnouncements: widget.controller.unreadAnnouncementsCount,
          onOpenAnnouncements: widget.onOpenAnnouncements,
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.myTeamTitle,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: GmColors.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    s.teamSubtitle(
                      widget.controller.team.length,
                      s.isAr ? viewer.scopeLabelAr : viewer.scopeLabel,
                    ),
                    style: const TextStyle(
                      fontSize: 12,
                      color: GmColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.zero,
              child: GmHeaderActions(
                localeController: widget.localeController,
                unreadAnnouncements: widget.controller.unreadAnnouncementsCount,
                onOpenAnnouncements: widget.onOpenAnnouncements,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Reports to · GPM card
        InkWell(
          onTap: () => _call(
            context,
            viewer.reportsToName,
            viewer.reportsToPhone,
          ),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                GmAvatar(
                  initials: viewer.reportsToInitials,
                  accent: GmColors.purple,
                  size: 40,
                  showGlowRing: true,
                  ringColor: GmColors.purple,
                  photo: viewer.reportsToPhoto,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.reportsToRole(viewer.reportsToRole),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: GmColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        viewer.reportsToName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: GmColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Search input
        TextField(
          key: const Key('team_search_field'),
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(color: GmColors.textPrimary, fontSize: 15),
          decoration: InputDecoration(
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: GmColors.sky,
              size: 22,
            ),
            hintText: s.searchTeamHint,
            hintStyle: const TextStyle(
              color: GmColors.textDim,
              fontSize: 15,
            ),
            border: const UnderlineInputBorder(
              borderSide: BorderSide(color: GmColors.divider),
            ),
            enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: GmColors.divider),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: GmColors.sky),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Role filter tabs: All | Supervisors | Camp Mgrs | Amirs
        Row(
          children: [
            _RoleFilterTab(
              label: s.filterAll,
              active: _roleFilter == null,
              onTap: () => setState(() => _roleFilter = null),
            ),
            if (hasSupervisors)
              _RoleFilterTab(
                label: s.roleSupervisors,
                active: _roleFilter == GmTeamRole.supervisor,
                onTap: () =>
                    setState(() => _roleFilter = GmTeamRole.supervisor),
              ),
            if (hasCampManagers)
            _RoleFilterTab(
              label: s.roleCampMgrs,
              active: _roleFilter == GmTeamRole.campManager,
              onTap: () => setState(() => _roleFilter = GmTeamRole.campManager),
            ),
            _RoleFilterTab(
              label: s.roleAmirs,
              active: _roleFilter == GmTeamRole.amir,
              onTap: () => setState(() => _roleFilter = GmTeamRole.amir),
            ),
          ],
        ),
        const Divider(color: GmColors.divider, height: 1),
        const SizedBox(height: 6),

        // Team list
        ...List.generate(members.length, (i) {
          final m = members[i];
          final stars = m.starCount > 0 ? '${'★' * m.starCount} ' : '';
          return Column(
            children: [
              InkWell(
                onTap: () => widget.onOpenMember(m),
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      GmAvatar(
                        initials: m.initials,
                        accent: m.avatarAccent,
                        size: 46,
                        showOnlineDot: true,
                        online: m.online,
                        photo: gmPhotoFor(m.name),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.name,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: GmColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                if (stars.isNotEmpty)
                                  Text(
                                    stars,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: GmColors.sky,
                                    ),
                                  ),
                                Flexible(
                                  child: Text(
                                    '${s.roleSingle(m.role)} · ${m.assignmentLabel}',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: GmColors.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (widget.controller.overdueTasksFor(m) > 0) ...[
                              const SizedBox(height: 4),
                              Text(
                                s.overdueTaskBadge,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.7,
                                  color: GmColors.coral,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => _call(context, m.name, m.phone),
                        icon: const Icon(
                          Icons.phone_outlined,
                          color: GmColors.emerald,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (i < members.length - 1)
                const Divider(color: GmColors.divider, height: 1),
            ],
          );
        }),
      ]),
    );
  }
}

class _RoleFilterTab extends StatelessWidget {
  const _RoleFilterTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? GmColors.sky : GmColors.textSecondary,
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              height: 2.5,
              width: active ? 56 : 0,
              decoration: BoxDecoration(
                color: GmColors.sky,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
