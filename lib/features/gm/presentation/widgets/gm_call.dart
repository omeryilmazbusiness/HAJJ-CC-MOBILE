import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../i18n/gm_strings.dart';
import 'gm_scaffold_bg.dart';

/// Opens the phone's dialer with [phone]. Where nothing can place a call
/// (a desktop browser), the number is shown instead.
Future<void> gmCall(
  BuildContext context,
  GmStrings strings,
  String name,
  String phone,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final uri = Uri(scheme: 'tel', path: phone.replaceAll(' ', ''));
  bool opened;
  try {
    opened = await launchUrl(uri);
  } catch (_) {
    opened = false;
  }
  if (!opened && messenger.mounted) {
    showGmToastOn(messenger, strings.callingToast(name, phone));
  }
}
