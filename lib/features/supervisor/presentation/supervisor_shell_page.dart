import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/app_locale.dart';
import '../../gm/presentation/pages/gm_shell_page.dart';
import '../../gm/state/gm_controller.dart';
import '../data/supervisor_mock_data.dart';

/// Root 5-tab mobile shell for the Region Supervisor (Iraq) on mock data.
///
/// Reuses the field-leader shell and screens of the Sector GM module; the
/// Supervisor's scope (one region, its camps, Camp Managers and Amirs, and
/// escalation to the Sector GM) comes from [SupervisorMockData.scenario].
class SupervisorShellPage extends StatelessWidget {
  const SupervisorShellPage({
    super.key,
    required this.localeController,
    this.controller,
    this.onSignOut,
  });

  final LocaleController localeController;

  /// Optional injected controller (tests); otherwise the shell creates one
  /// from the Supervisor mock data.
  final GmController? controller;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    return GmShellPage(
      localeController: localeController,
      gmController: controller,
      scenario: SupervisorMockData.scenario,
      onSignOut: onSignOut,
    );
  }
}
