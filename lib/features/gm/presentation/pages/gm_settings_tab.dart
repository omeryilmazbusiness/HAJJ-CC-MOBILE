import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../i18n/gm_strings.dart';
import '../../state/gm_controller.dart';
import '../widgets/gm_scaffold_bg.dart';

/// Settings screen matching Page 6 of the design PDF.
/// Strictly limited to GM allowed settings: Language (EN/AR), Notifications, About, Sign out.
class GmSettingsTab extends StatelessWidget {
  const GmSettingsTab({
    super.key,
    required this.controller,
    required this.localeController,
    required this.onOpenAnnouncements,
    required this.onSignOut,
  });

  final GmController controller;
  final LocaleController localeController;
  final VoidCallback onOpenAnnouncements;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final s = GmStrings.of(localeController.locale);
    final viewer = controller.viewer;
    final prefs = controller.notificationPrefs;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 128),
      children: [
        GmTopBar(
          localeController: localeController,
          unreadAnnouncements: controller.unreadAnnouncementsCount,
          onOpenAnnouncements: onOpenAnnouncements,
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
                    s.settingsTitle,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: GmColors.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    s.settingsVersion,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: GmColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.zero,
              child: GmHeaderActions(
                localeController: localeController,
                unreadAnnouncements: controller.unreadAnnouncementsCount,
                onOpenAnnouncements: onOpenAnnouncements,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Profile header
        Row(
          children: [
            GmAvatar(
              initials: viewer.initials,
              accent: GmColors.sky,
              size: 72,
              showGlowRing: true,
              photo: viewer.photo,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.isAr ? viewer.nameAr : viewer.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.3,
                      color: GmColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        viewer.starsLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          color: GmColors.amber,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          s.isAr ? viewer.roleFullAr : viewer.roleFull,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: GmColors.amber,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),

        // LANGUAGE section
        _SectionLabel(s.sectionLanguage),
        const SizedBox(height: 8),
        _LanguageRow(
          label: 'English',
          selected: localeController.locale == AppLocale.en,
          onTap: () => localeController.setLocale(AppLocale.en),
        ),
        const Divider(color: GmColors.divider, height: 1),
        _LanguageRow(
          label: 'العربية',
          selected: localeController.locale == AppLocale.ar,
          onTap: () => localeController.setLocale(AppLocale.ar),
        ),
        const SizedBox(height: 26),

        // NOTIFICATIONS section
        _SectionLabel(s.sectionNotifications),
        const SizedBox(height: 8),
        _NotifSwitchRow(
          icon: Icons.access_time_rounded,
          iconColor: GmColors.coral,
          label: s.notifOverdue,
          value: prefs.overdueTasks,
          onChanged: (v) => controller.updateNotificationPrefs(
            prefs.copyWith(overdueTasks: v),
          ),
        ),
        const Divider(color: GmColors.divider, height: 1),
        _NotifSwitchRow(
          icon: Icons.warning_amber_rounded,
          iconColor: GmColors.amber,
          label: s.notifCritical,
          value: prefs.criticalIssues,
          onChanged: (v) => controller.updateNotificationPrefs(
            prefs.copyWith(criticalIssues: v),
          ),
        ),
        const Divider(color: GmColors.divider, height: 1),
        _NotifSwitchRow(
          icon: Icons.campaign_outlined,
          iconColor: GmColors.purple,
          label: s.notifAnnouncements,
          value: prefs.announcements,
          onChanged: (v) => controller.updateNotificationPrefs(
            prefs.copyWith(announcements: v),
          ),
        ),
        const Divider(color: GmColors.divider, height: 1),
        _NotifSwitchRow(
          icon: Icons.volume_up_outlined,
          iconColor: GmColors.sky,
          label: s.notifSound,
          value: prefs.soundAndVibration,
          onChanged: (v) => controller.updateNotificationPrefs(
            prefs.copyWith(soundAndVibration: v),
          ),
        ),
        const SizedBox(height: 26),

        // ACCOUNT section
        _SectionLabel(s.sectionAccount),
        const SizedBox(height: 8),
        InkWell(
          onTap: () {
            showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                backgroundColor: const Color(0xFF0C1829),
                title: const Text(
                  'HAJJ 360 · v1.0',
                  style: TextStyle(color: GmColors.textPrimary),
                ),
                content: Text(
                  s.isAr
                      ? viewer.aboutDescriptionAr
                      : viewer.aboutDescription,
                  style: const TextStyle(color: GmColors.textSecondary),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(s.close),
                  ),
                ],
              ),
            );
          },
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: GmColors.textMuted,
                  size: 22,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    s.aboutLabel,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: GmColors.textPrimary,
                    ),
                  ),
                ),
                const Text(
                  'v1.0',
                  style: TextStyle(
                    fontSize: 14,
                    color: GmColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(color: GmColors.divider, height: 1),
        InkWell(
          key: const Key('gm_sign_out_button'),
          onTap: onSignOut,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Row(
              children: [
                const Icon(
                  Icons.logout_rounded,
                  color: GmColors.coral,
                  size: 22,
                ),
                const SizedBox(width: 14),
                Text(
                  s.signOutLabel,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: GmColors.coral,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.5,
        color: GmColors.textMuted,
      ),
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Row(
          children: [
            const Icon(
              Icons.language_rounded,
              color: GmColors.sky,
              size: 22,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w600,
                  color: GmColors.textPrimary,
                ),
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_rounded,
                color: GmColors.emerald,
                size: 22,
              ),
          ],
        ),
      ),
    );
  }
}

class _NotifSwitchRow extends StatelessWidget {
  const _NotifSwitchRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: GmColors.textPrimary,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: GmColors.sky,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: const Color(0xFF283447),
            trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
          ),
        ],
      ),
    );
  }
}
