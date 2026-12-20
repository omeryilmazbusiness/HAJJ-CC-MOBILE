import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../i18n/gm_strings.dart';
import '../../state/gm_controller.dart';
import 'gm_scaffold_bg.dart';

/// Announcements bottom sheet. Everyone reads; a role with
/// `announcement.publish` (GPM, Sector GM in the backend defaults) can also
/// publish to its own scope. A Region Supervisor reads only.
Future<void> showGmAnnouncementsSheet({
  required BuildContext context,
  required GmController controller,
  required LocaleController localeController,
}) async {
  controller.markAllAnnouncementsRead();
  final s = GmStrings.of(localeController.locale);

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return AnimatedBuilder(
        animation: controller,
        builder: (ctx, _) => Directionality(
        textDirection: localeController.textDirection,
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.78,
          ),
          decoration: const BoxDecoration(
            color: Color(0xFF0A1424),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: Color(0x3838BDF8), width: 1),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: GmColors.textDim,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 16, 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.campaign_outlined,
                      color: GmColors.purple,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.announcementsTitle,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: GmColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            controller.canPublishAnnouncements
                                ? s.publishScopeNotice(
                                    s.isAr
                                        ? controller.viewer.scopeLabelAr
                                        : controller.viewer.scopeLabel,
                                  )
                                : s.readOnlyNotice,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: GmColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (controller.canPublishAnnouncements)
                      IconButton(
                        key: const Key('announcement_compose_button'),
                        tooltip: s.newAnnouncement,
                        onPressed: () => _openCompose(
                          ctx,
                          controller,
                          localeController,
                        ),
                        icon: const Icon(
                          Icons.edit_note_rounded,
                          color: GmColors.sky,
                        ),
                      ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: GmColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: GmColors.divider, height: 1),
              Flexible(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                  shrinkWrap: true,
                  itemCount: controller.announcements.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, index) {
                    final a = controller.announcements[index];
                    return GmGlassCard(
                      borderColor: a.isUrgent
                          ? GmColors.coral.withValues(alpha: 0.45)
                          : GmColors.cardBorder,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (a.isUrgent) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: GmColors.coral.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    s.urgentBadge,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                      color: GmColors.coral,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Expanded(
                                child: Text(
                                  a.senderRole,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: GmColors.sky,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                s.isAr ? a.timeAgoAr : a.timeAgo,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: GmColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            s.isAr ? a.titleAr : a.title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: GmColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            s.isAr ? a.bodyAr : a.body,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: GmColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            a.senderName,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: GmColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        ),
      );
    },
  );
}

Future<void> _openCompose(
  BuildContext context,
  GmController controller,
  LocaleController localeController,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ComposeAnnouncementSheet(
      controller: controller,
      localeController: localeController,
    ),
  );
}

class _ComposeAnnouncementSheet extends StatefulWidget {
  const _ComposeAnnouncementSheet({
    required this.controller,
    required this.localeController,
  });

  final GmController controller;
  final LocaleController localeController;

  @override
  State<_ComposeAnnouncementSheet> createState() =>
      _ComposeAnnouncementSheetState();
}

class _ComposeAnnouncementSheetState extends State<_ComposeAnnouncementSheet> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  bool _urgent = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  bool get _valid =>
      _title.text.trim().isNotEmpty && _body.text.trim().isNotEmpty;

  InputDecoration _decoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: GmColors.textDim),
    filled: true,
    fillColor: const Color(0xFF0F1B2E),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = GmStrings.of(widget.localeController.locale);
    return Directionality(
      textDirection: widget.localeController.textDirection,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xFF0A1424),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: Color(0x3838BDF8), width: 1),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.newAnnouncement,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: GmColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('announcement_title_field'),
                  controller: _title,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(color: GmColors.textPrimary),
                  decoration: _decoration(s.announcementTitleHint),
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const Key('announcement_body_field'),
                  controller: _body,
                  onChanged: (_) => setState(() {}),
                  minLines: 3,
                  maxLines: 6,
                  style: const TextStyle(color: GmColors.textPrimary),
                  decoration: _decoration(s.announcementBodyHint),
                ),
                const SizedBox(height: 6),
                Material(
                  type: MaterialType.transparency,
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _urgent,
                    activeThumbColor: GmColors.coral,
                    onChanged: (v) => setState(() => _urgent = v),
                    title: Text(
                      s.markUrgent,
                      style: const TextStyle(color: GmColors.textPrimary),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('announcement_publish_button'),
                    onPressed: _valid
                        ? () {
                            final messenger = ScaffoldMessenger.of(context);
                            final ok = widget.controller.publishAnnouncement(
                              title: _title.text,
                              body: _body.text,
                              urgent: _urgent,
                            );
                            Navigator.of(context).pop();
                            if (ok) {
                              showGmToastOn(
                                messenger,
                                s.announcementPublishedToast,
                              );
                            }
                          }
                        : null,
                    icon: const Icon(Icons.campaign_outlined),
                    label: Text(
                      s.publish,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: GmColors.sky,
                      foregroundColor: const Color(0xFF04111F),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
