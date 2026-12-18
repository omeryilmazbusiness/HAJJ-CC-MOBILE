import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../i18n/gm_strings.dart';
import '../../state/gm_controller.dart';
import 'gm_scaffold_bg.dart';

/// Read-only GPM Announcements bottom sheet.
/// Per GM Yetki Rehberi: GM can only READ announcements from GPM (cannot create/publish).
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
      return Directionality(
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
                            s.readOnlyNotice,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: GmColors.textMuted,
                            ),
                          ),
                        ],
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
      );
    },
  );
}
