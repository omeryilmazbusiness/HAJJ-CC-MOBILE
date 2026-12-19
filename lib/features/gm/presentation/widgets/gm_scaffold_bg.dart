import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../models/gm_models.dart';
import '../../i18n/gm_strings.dart';
import 'gm_motion.dart';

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
  static const Color textMuted = Color(0xFFA3B1C6);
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

/// Obsidian background: three soft colour glows + a faint grid fading downward
/// (matches the Page 2 design: cyan top-right, emerald left, indigo bottom-right).
class GmHudBackground extends StatelessWidget {
  const GmHudBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: Color(0xFF080C14))),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.8, -1.05),
                radius: 0.95,
                colors: [
                  const Color(0xFF38BDF8).withValues(alpha: 0.30),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-1.25, 0.2),
                radius: 0.95,
                colors: [
                  const Color(0xFF34D399).withValues(alpha: 0.17),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(1.1, 1.05),
                radius: 0.95,
                colors: [
                  const Color(0xFF6366F1).withValues(alpha: 0.22),
                  Colors.transparent,
                ],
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
    const step = 32.0;
    final rect = Offset.zero & size;
    canvas.saveLayer(rect, Paint());
    final paint = Paint()
      ..color = const Color(0x06FFFFFF)
      ..strokeWidth = 1;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    final fade = Paint()
      ..blendMode = BlendMode.dstIn
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white, Colors.transparent],
        stops: [0.0, 0.72],
      ).createShader(rect);
    canvas.drawRect(rect, fade);
    canvas.restore();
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
                  BoxShadow(color: Color(0xFF38BDF8), blurRadius: 8),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              s.brand,
              style: const TextStyle(
                fontSize: 10,
                height: 1.4,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.0,
                color: Color(0xD97DD3FC),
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
        GmPressScale(
          child: GestureDetector(
            key: const Key('gm_lang_toggle'),
            behavior: HitTestBehavior.opaque,
            onTap: () => localeController
                .setLocale(isAr ? AppLocale.en : AppLocale.ar),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.language_rounded,
                    size: 22,
                    color: GmColors.sky,
                  ),
                  const SizedBox(width: 5),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Text(
                      isAr ? 'EN' : 'عربي',
                      key: ValueKey(isAr),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: GmColors.sky,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        GmPressScale(
          child: GestureDetector(
            key: const Key('gm_announcements_bell'),
            behavior: HitTestBehavior.opaque,
            onTap: onOpenAnnouncements,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(
                    Icons.notifications_none_rounded,
                    size: 25,
                    color: Color(0xFFE2E8F0),
                  ),
                  if (unreadAnnouncements > 0)
                    PositionedDirectional(
                      top: 8,
                      end: 9,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: GmColors.coral,
                          border: Border.all(
                            color: const Color(0xFF0B1120),
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Glass card (design `.tcard`): soft white gradient, hairline border, blur.
class GmGlassCard extends StatelessWidget {
  const GmGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 20,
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
    final radius = BorderRadius.circular(borderRadius);
    final content = ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: borderColor ?? const Color(0x1FFFFFFF),
              width: 1,
            ),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x12FFFFFF), Color(0x08FFFFFF)],
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x4D000000),
                blurRadius: 24,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: child,
          ),
        ),
      ),
    );

    if (onTap == null) return content;
    return GmPressScale(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: content,
        ),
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
    this.photo,
    this.ringColor,
  });

  final String initials;
  final Color accent;
  final double size;
  final bool showOnlineDot;
  final bool online;
  final bool showGlowRing;
  final String? photo;
  final Color? ringColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (photo != null)
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: showGlowRing
                    ? [
                        BoxShadow(
                          color: (ringColor ?? GmColors.sky)
                              .withValues(alpha: 0.55),
                          blurRadius: 0,
                          spreadRadius: 2,
                        ),
                        BoxShadow(
                          color: (ringColor ?? GmColors.sky)
                              .withValues(alpha: 0.3),
                          blurRadius: 18,
                          spreadRadius: 2,
                        ),
                      ]
                    : null,
              ),
              child: ClipOval(
                child: Image.asset(photo!, fit: BoxFit.cover),
              ),
            )
          else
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
                  border: Border.all(color: const Color(0xFF0B1120), width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Maps a team member's name to the design's portrait photos.
String? gmPhotoFor(String name) {
  const a = 'assets/images/avatars/';
  const ph = ['${a}891bb.jpg', '${a}f4bb5.jpg', '${a}2f2b1.jpg', '${a}d6c9d.jpg'];
  const by = {
    'Mansour Al-Zahrani': 1,
    'Omar Khalifa': 2,
    'Yusuf Demir': 3,
    'Hassan Al-Ghamdi': 2,
    'Ibrahim Kaya': 3,
    'Tariq Mahmoud': 1,
    'Saad Al-Otaibi': 0,
    'Rashid Al-Dosari': 2,
    'Bilal Yildiz': 3,
    'Khaled Nasser': 1,
    'Murat Aksoy': 3,
    'Ahmed Salem': 2,
    'Zaid Hamdan': 0,
    'Hamza Qureshi': 1,
    'Faisal Al-Harbi': 0,
    'Abdullah Al-Qahtani': 1,
  };
  final i = by[name];
  return i == null ? null : ph[i];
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
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 22),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(33),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            height: 66,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x26FFFFFF), Color(0x0DFFFFFF)],
              ),
              borderRadius: BorderRadius.circular(33),
              border: Border.all(color: const Color(0x29FFFFFF), width: 1),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x8C000000),
                  blurRadius: 40,
                  offset: Offset(0, 18),
                ),
              ],
            ),
            child: Row(
              children: List.generate(items.length, (idx) {
                final item = items[idx];
                final active = idx == currentIndex;
                final color =
                    active ? GmColors.sky : const Color(0xFFA3B1C6);
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(left: idx == 0 ? 0 : 1, right: 1),
                    child: GestureDetector(
                      key: Key('gm_nav_$idx'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onSelect(idx),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 320),
                        curve: Curves.easeOutCubic,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          gradient: active
                              ? const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0x3DFFFFFF),
                                    Color(0x12FFFFFF),
                                  ],
                                )
                              : null,
                          border: active
                              ? Border.all(
                                  color: const Color(0x1AFFFFFF),
                                  width: 1,
                                )
                              : null,
                          boxShadow: active
                              ? const [
                                  BoxShadow(
                                    color: Color(0x4D38BDF8),
                                    blurRadius: 22,
                                  ),
                                ]
                              : null,
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AnimatedScale(
                                  scale: active ? 1.08 : 1.0,
                                  duration: const Duration(milliseconds: 320),
                                  curve: Curves.easeOutBack,
                                  child: Icon(item.$1, size: 24, color: color),
                                ),
                                const SizedBox(height: 3),
                                AnimatedDefaultTextStyle(
                                  duration: const Duration(milliseconds: 250),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: color,
                                  ),
                                  child: Text(
                                    item.$2,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            if (item.$3 > 0)
                              Positioned(
                                top: 4,
                                left: null,
                                right: 14,
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minWidth: 18,
                                    minHeight: 18,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: GmColors.coral,
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Text(
                                    '${item.$3}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF080C14),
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
              }),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small brand row used above screen headers (`● HAJJ 360`).
class GmBrandRow extends StatelessWidget {
  const GmBrandRow({super.key});

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (context) {
        final isAr = Directionality.of(context) == TextDirection.rtl;
        return Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: GmColors.sky,
                boxShadow: [BoxShadow(color: Color(0xFF38BDF8), blurRadius: 8)],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              isAr ? 'حج 360' : 'HAJJ 360',
              style: const TextStyle(
                fontSize: 10,
                height: 1.4,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.0,
                color: Color(0xD97DD3FC),
              ),
            ),
          ],
        );
      },
    );
  }
}
