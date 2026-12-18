import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../models/gm_models.dart';
import '../../i18n/gm_strings.dart';

/// Shows a toast/snackbar notification above the floating nav bar,
/// immediately removing any existing one.
void showGmToast(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..removeCurrentSnackBar()
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF0E2336),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 92),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: GmColors.sky.withValues(alpha: 0.3)),
        ),
        duration: const Duration(seconds: 2),
        content: Text(
          message,
          style: const TextStyle(color: GmColors.textPrimary),
        ),
      ),
    );
}

/// Shared design tokens calibrated to the HAJJ 360 GM dark HUD screenshots.
class GmColors {
  const GmColors._();

  static const Color bgTop = Color(0xFF061321);
  static const Color bgMid = Color(0xFF060C16);
  static const Color bgBottom = Color(0xFF050811);
  static const Color radialGlow = Color(0x2E38BDF8);

  static const Color cardFill = Color(0xCC0D1827);
  static const Color cardFillSoft = Color(0x990C1625);
  static const Color cardBorder = Color(0x2894A3B8);
  static const Color divider = Color(0x1E94A3B8);

  static const Color sky = Color(0xFF38BDF8);
  static const Color emerald = Color(0xFF34D399);
  static const Color amber = Color(0xFFF59E0B);
  static const Color coral = Color(0xFFFB7185);
  static const Color red = Color(0xFFF87171);
  static const Color purple = Color(0xFFA78BFA);

  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFCBD5E1);
  static const Color textMuted = Color(0xFF8395AD);
  static const Color textDim = Color(0xFF566882);

  static Color programColor(GmProgram program) {
    switch (program) {
      case GmProgram.imtithal:
        return sky;
      case GmProgram.cahiziye:
        return emerald;
      case GmProgram.qAndQ:
        return amber;
    }
  }

  static IconData programIcon(GmProgram program) {
    switch (program) {
      case GmProgram.imtithal:
        return Icons.description_outlined;
      case GmProgram.cahiziye:
        return Icons.check_circle_outline_rounded;
      case GmProgram.qAndQ:
        return Icons.balance_rounded;
    }
  }

  static Color severityColor(GmIssueSeverity severity) {
    switch (severity) {
      case GmIssueSeverity.critical:
        return coral;
      case GmIssueSeverity.major:
        return amber;
      case GmIssueSeverity.minor:
        return sky;
    }
  }
}

/// Atmospheric dark navy HUD background with top cyan radial glow and faint grid.
class GmHudBackground extends StatelessWidget {
  const GmHudBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [GmColors.bgTop, GmColors.bgMid, GmColors.bgBottom],
                stops: [0.0, 0.42, 1.0],
              ),
            ),
          ),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.15, -0.85),
                radius: 1.05,
                colors: [GmColors.radialGlow, Colors.transparent],
              ),
            ),
          ),
        ),
        const Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _HudGridPainter()),
          ),
        ),
        child,
      ],
    );
  }
}

class _HudGridPainter extends CustomPainter {
  const _HudGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const step = 36.0;
    final paint = Paint()
      ..color = const Color(0x0B38BDF8)
      ..strokeWidth = 0.7;

    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Top brand bar (`● HAJJ 360`) + language switcher + announcement bell.
class GmTopBar extends StatelessWidget {
  const GmTopBar({
    super.key,
    required this.localeController,
    required this.unreadAnnouncements,
    required this.onOpenAnnouncements,
    this.leadingBackLabel,
    this.onBack,
  });

  final LocaleController localeController;
  final int unreadAnnouncements;
  final VoidCallback onOpenAnnouncements;
  final String? leadingBackLabel;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final s = GmStrings.of(localeController.locale);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: GmColors.sky,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x9938BDF8),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              s.brand,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 2.4,
                color: GmColors.textSecondary,
              ),
            ),
          ],
        ),
        if (leadingBackLabel != null) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              InkWell(
                onTap: onBack ?? () => Navigator.of(context).maybePop(),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.chevron_left_rounded,
                        color: GmColors.sky,
                        size: 24,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        leadingBackLabel!,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: GmColors.sky,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              _HeaderActions(
                localeController: localeController,
                unreadAnnouncements: unreadAnnouncements,
                onOpenAnnouncements: onOpenAnnouncements,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Reusable language toggle (`🌐 عربي` / `🌐 EN`) + bell icon with red badge.
class GmHeaderActions extends StatelessWidget {
  const GmHeaderActions({
    super.key,
    required this.localeController,
    required this.unreadAnnouncements,
    required this.onOpenAnnouncements,
  });

  final LocaleController localeController;
  final int unreadAnnouncements;
  final VoidCallback onOpenAnnouncements;

  @override
  Widget build(BuildContext context) {
    return _HeaderActions(
      localeController: localeController,
      unreadAnnouncements: unreadAnnouncements,
      onOpenAnnouncements: onOpenAnnouncements,
    );
  }
}

class _HeaderActions extends StatelessWidget {
  const _HeaderActions({
    required this.localeController,
    required this.unreadAnnouncements,
    required this.onOpenAnnouncements,
  });

  final LocaleController localeController;
  final int unreadAnnouncements;
  final VoidCallback onOpenAnnouncements;

  @override
  Widget build(BuildContext context) {
    final isAr = localeController.locale == AppLocale.ar;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          key: const Key('gm_lang_toggle'),
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: const Color(0xCC0D1B2E),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: GmColors.sky.withValues(alpha: 0.35),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _LangSegment(
                label: 'EN',
                selected: !isAr,
                onTap: () => localeController.setLocale(AppLocale.en),
              ),
              const SizedBox(width: 2),
              _LangSegment(
                label: 'عربي',
                selected: isAr,
                onTap: () => localeController.setLocale(AppLocale.ar),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        InkWell(
          key: const Key('gm_announcements_bell'),
          onTap: onOpenAnnouncements,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  size: 24,
                  color: GmColors.textPrimary,
                ),
                if (unreadAnnouncements > 0)
                  Positioned(
                    right: 0,
                    top: -1,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: GmColors.coral,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0xAAFB7185),
                            blurRadius: 6,
                          ),
                        ],
                      ),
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

class _LangSegment extends StatelessWidget {
  const _LangSegment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: selected ? GmColors.sky : Colors.transparent,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: selected ? const Color(0xFF04111F) : GmColors.textMuted,
          ),
        ),
      ),
    );
  }
}

/// Glassmorphic dark card matching the HAJJ 360 mobile design language.
class GmGlassCard extends StatelessWidget {
  const GmGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 18,
    this.borderColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: GmColors.cardFill,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: borderColor ?? GmColors.cardBorder,
          width: 1,
        ),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xD9112035),
            Color(0xCC0A1322),
          ],
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: child,
      ),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadius),
        child: content,
      ),
    );
  }
}

/// Circular stylized avatar with optional status indicator dot and cyan halo.
class GmAvatar extends StatelessWidget {
  const GmAvatar({
    super.key,
    required this.initials,
    required this.accent,
    this.size = 48,
    this.showOnlineDot = false,
    this.online = true,
    this.showGlowRing = false,
  });

  final String initials;
  final Color accent;
  final double size;
  final bool showOnlineDot;
  final bool online;
  final bool showGlowRing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accent.withValues(alpha: 0.35),
                  const Color(0xFF102238),
                ],
              ),
              border: Border.all(
                color: showGlowRing
                    ? GmColors.sky.withValues(alpha: 0.75)
                    : accent.withValues(alpha: 0.45),
                width: showGlowRing ? 2.2 : 1.5,
              ),
              boxShadow: showGlowRing
                  ? [
                      BoxShadow(
                        color: GmColors.sky.withValues(alpha: 0.25),
                        blurRadius: 16,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: Text(
                initials,
                style: TextStyle(
                  fontSize: size * 0.34,
                  fontWeight: FontWeight.w700,
                  color: GmColors.textPrimary,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ),
          if (showOnlineDot)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: size * 0.26,
                height: size * 0.26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: online ? GmColors.emerald : GmColors.sky,
                  border: Border.all(color: GmColors.bgMid, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Crisp vector-painted flag badge for Egypt, Iraq, and Türkiye.
class GmRegionFlag extends StatelessWidget {
  const GmRegionFlag({
    super.key,
    required this.region,
    this.width = 40,
    this.height = 28,
  });

  final GmRegion region;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(painter: _FlagPainter(region)),
      ),
    );
  }
}

class _FlagPainter extends CustomPainter {
  const _FlagPainter(this.region);

  final GmRegion region;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    switch (region) {
      case GmRegion.egypt:
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w, h / 3),
          Paint()..color = const Color(0xFFCE1126),
        );
        canvas.drawRect(
          Rect.fromLTWH(0, h / 3, w, h / 3),
          Paint()..color = Colors.white,
        );
        canvas.drawRect(
          Rect.fromLTWH(0, h * 2 / 3, w, h / 3),
          Paint()..color = const Color(0xFF111111),
        );
        canvas.drawCircle(
          Offset(w / 2, h / 2),
          h * 0.11,
          Paint()..color = const Color(0xFFC09300),
        );
        break;
      case GmRegion.iraq:
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w, h / 3),
          Paint()..color = const Color(0xFFCE1126),
        );
        canvas.drawRect(
          Rect.fromLTWH(0, h / 3, w, h / 3),
          Paint()..color = Colors.white,
        );
        canvas.drawRect(
          Rect.fromLTWH(0, h * 2 / 3, w, h / 3),
          Paint()..color = const Color(0xFF111111),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(w / 2, h / 2),
              width: w * 0.42,
              height: h * 0.12,
            ),
            const Radius.circular(2),
          ),
          Paint()..color = const Color(0xFF007A3D),
        );
        break;
      case GmRegion.turkiye:
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w, h),
          Paint()..color = const Color(0xFFE30A17),
        );
        canvas.drawCircle(
          Offset(w * 0.42, h * 0.5),
          h * 0.27,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(
          Offset(w * 0.48, h * 0.5),
          h * 0.21,
          Paint()..color = const Color(0xFFE30A17),
        );
        canvas.drawCircle(
          Offset(w * 0.65, h * 0.5),
          h * 0.085,
          Paint()..color = Colors.white,
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _FlagPainter oldDelegate) =>
      oldDelegate.region != region;
}

/// Floating glassmorphic bottom navigation pill matching all 6 main screenshots.
class GmFloatingNavBar extends StatelessWidget {
  const GmFloatingNavBar({
    super.key,
    required this.currentIndex,
    required this.issuesBadgeCount,
    required this.strings,
    required this.onSelect,
  });

  final int currentIndex;
  final int issuesBadgeCount;
  final GmStrings strings;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.track_changes_rounded, strings.navCommand, 0),
      (Icons.check_box_outlined, strings.navTasks, 0),
      (Icons.warning_amber_rounded, strings.navIssues, issuesBadgeCount),
      (Icons.people_outline_rounded, strings.navTeam, 0),
      (Icons.tune_rounded, strings.navSettings, 0),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            height: 68,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xCC162134),
              borderRadius: BorderRadius.circular(34),
              border: Border.all(
                color: const Color(0x40CBD5E1),
                width: 1,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x88020612),
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              children: List.generate(items.length, (idx) {
                final item = items[idx];
                final active = idx == currentIndex;
                return Expanded(
                  child: GestureDetector(
                    key: Key('gm_nav_$idx'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelect(idx),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        gradient: active
                            ? const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0x4038BDF8),
                                  Color(0x1A38BDF8),
                                ],
                              )
                            : null,
                        border: active
                            ? Border.all(
                                color: const Color(0x667DD3FC),
                                width: 1,
                              )
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(
                                item.$1,
                                size: 22,
                                color: active
                                    ? GmColors.sky
                                    : GmColors.textSecondary
                                        .withValues(alpha: 0.78),
                              ),
                              if (item.$3 > 0)
                                Positioned(
                                  right: -11,
                                  top: -6,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5.5,
                                      vertical: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: GmColors.coral,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '${item.$3}',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.$2,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight:
                                  active ? FontWeight.w600 : FontWeight.w500,
                              color: active
                                  ? GmColors.sky
                                  : GmColors.textSecondary
                                      .withValues(alpha: 0.75),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
