import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/app_locale.dart';
import '../../gm/presentation/pages/gm_shell_page.dart';
import '../../gm/state/gm_controller.dart';
import '../data/camp_manager_mock_data.dart';

/// Root 5-tab mobile shell for the Camp Manager (Camp 3, Iraq) on mock data.
///
/// Reuses the field-leader shell and screens of the Sector GM module; the
/// Camp Manager's scope (one camp, its blocks and Amirs, and escalation to
/// the Region Supervisor) comes from [CampManagerMockData.scenario].
class CampManagerShellPage extends StatelessWidget {
  const CampManagerShellPage({
    super.key,
    required this.localeController,
    this.controller,
    this.permissions,
    this.onSignOut,
  });

  final LocaleController localeController;

  /// Optional injected controller (tests); otherwise the shell creates one
  /// from the Camp Manager mock data.
  final GmController? controller;

  /// Backend permissions of the signed-in user; the mock role defaults
  /// when null.
  final List<String>? permissions;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    return GmShellPage(
      localeController: localeController,
      gmController: controller,
      scenario: permissions == null
          ? CampManagerMockData.scenario
          : CampManagerMockData.scenario.withPermissions(permissions!),
      onSignOut: onSignOut,
    );
  }
}
