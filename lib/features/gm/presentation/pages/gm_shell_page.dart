import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../data/gm_mock_data.dart';
import '../../i18n/gm_strings.dart';
import '../../models/gm_models.dart';
import '../../state/gm_controller.dart';
import '../widgets/gm_announcements_sheet.dart';
import '../widgets/gm_motion.dart';
import '../widgets/gm_scaffold_bg.dart';
import 'gm_command_tab.dart';
import 'gm_issue_detail_page.dart';
import 'gm_issues_tab.dart';
import 'gm_settings_tab.dart';
import 'gm_task_detail_page.dart';
import 'gm_tasks_tab.dart';
import 'gm_team_member_page.dart';
import 'gm_team_tab.dart';

/// Root 5-tab mobile shell for a field leader running on mock data: the
/// Sector GM (Arafat) by default, or another viewer via [scenario] (e.g. the
/// Region Supervisor).
class GmShellPage extends StatefulWidget {
  const GmShellPage({
    super.key,
    required this.localeController,
    this.gmController,
    this.scenario = GmMockData.scenario,
    this.permissions,
    this.onSignOut,
  });

  final LocaleController localeController;
  final GmController? gmController;

  /// Mock data set used when no [gmController] is injected.
  final GmScenario scenario;

  /// Backend permissions of the signed-in user, replacing the mock role's
  /// defaults so the UI offers exactly what the backend allows.
  final List<String>? permissions;
  final VoidCallback? onSignOut;

  @override
  State<GmShellPage> createState() => _GmShellPageState();
}

class _GmShellPageState extends State<GmShellPage> {
  late final bool _ownsController;
  late final GmController _controller;
  int _tabIndex = 0;
  GmRegion? _pendingIssuesRegion;
  int _regionSelectionVersion = 0;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.gmController == null;
    final perms = widget.permissions;
    _controller =
        widget.gmController ??
        GmController(
          scenario: perms == null
              ? widget.scenario
              : widget.scenario.withPermissions(perms),
        );
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _openAnnouncements() {
    showGmAnnouncementsSheet(
      context: context,
      controller: _controller,
      localeController: widget.localeController,
    );
  }

  void _openTask(GmTask task) {
    Navigator.of(context).push(
      gmRoute<void>(
        GmTaskDetailPage(
          taskId: task.id,
          controller: _controller,
          localeController: widget.localeController,
          onOpenAnnouncements: _openAnnouncements,
          onOpenMember: _openMember,
        ),
      ),
    );
  }

  void _openIssue(GmIssue issue) {
    Navigator.of(context).push(
      gmRoute<void>(
        GmIssueDetailPage(
          issueId: issue.id,
          controller: _controller,
          localeController: widget.localeController,
          onOpenAnnouncements: _openAnnouncements,
        ),
      ),
    );
  }

  void _openMember(GmTeamMember member) {
    Navigator.of(context).push(
      gmRoute<void>(
        GmTeamMemberPage(
          memberId: member.id,
          controller: _controller,
          localeController: widget.localeController,
          onOpenAnnouncements: _openAnnouncements,
          onOpenTask: _openTask,
        ),
      ),
    );
  }

  void _handleSignOut() {
    if (widget.onSignOut != null) {
      widget.onSignOut!();
      return;
    }
    final s = GmStrings.of(widget.localeController.locale);
    showGmToast(context, s.signedOutMockToast);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_controller, widget.localeController]),
      builder: (context, _) {
        final s = GmStrings.of(widget.localeController.locale);

        return Directionality(
          textDirection: widget.localeController.textDirection,
          child: Scaffold(
            backgroundColor: GmColors.bgBottom,
            body: GmHudBackground(
              child: SafeArea(
                bottom: false,
                child: Stack(
                  children: [
                    GmTabSwitcher(
                      index: _tabIndex,
                      children: [
                        GmCommandTab(
                          controller: _controller,
                          localeController: widget.localeController,
                          onOpenAnnouncements: _openAnnouncements,
                          onSelectRegion: (region) {
                            setState(() {
                              _pendingIssuesRegion = region;
                              _regionSelectionVersion++;
                              _tabIndex = 2; // Jump to Issues filtered by region
                            });
                          },
                          onOpenTask: _openTask,
                          onOpenIssue: _openIssue,
                        ),
                        GmTasksTab(
                          controller: _controller,
                          localeController: widget.localeController,
                          onOpenAnnouncements: _openAnnouncements,
                          onOpenTask: _openTask,
                        ),
                        GmIssuesTab(
                          controller: _controller,
                          localeController: widget.localeController,
                          onOpenAnnouncements: _openAnnouncements,
                          onOpenIssue: _openIssue,
                          initialRegionFilter: _pendingIssuesRegion,
                          regionSelectionVersion: _regionSelectionVersion,
                        ),
                        GmTeamTab(
                          controller: _controller,
                          localeController: widget.localeController,
                          onOpenAnnouncements: _openAnnouncements,
                          onOpenMember: _openMember,
                        ),
                        GmSettingsTab(
                          controller: _controller,
                          localeController: widget.localeController,
                          onOpenAnnouncements: _openAnnouncements,
                          onSignOut: _handleSignOut,
                        ),
                      ],
                    ),
                    // Floating Glassmorphic Bottom Navigation Pill
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: SafeArea(
                        top: false,
                        child: GmFloatingNavBar(
                          currentIndex: _tabIndex,
                          issuesBadgeCount: _controller.openIssuesBadgeCount,
                          strings: s,
                          onSelect: (idx) => setState(() => _tabIndex = idx),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
