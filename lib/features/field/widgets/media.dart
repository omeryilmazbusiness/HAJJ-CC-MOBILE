import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/i18n/lang.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_icon.dart';
import '../../../core/ui/motion.dart';
import '../../../core/ui/parts.dart';
import '../models/field_models.dart';
import 'field_scope.dart';

/// A photo that fills its box; the ground stays while it loads or if it is
/// gone.
class Picture extends StatelessWidget {
  const Picture(this.shot, {super.key, this.fit = BoxFit.cover, this.label});

  final Shot shot;
  final BoxFit fit;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final image = shot.image;
    Widget ground([String icon = 'camera']) => ColoredBox(
      color: const Color(0xFF14243A),
      child: Center(child: AppIcon(icon, size: 30, color: AppColors.muted)),
    );
    if (image == null) return ground(shot.isVideo ? 'film' : 'camera');
    return Image(
      image: image,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      gaplessPlayback: true,
      semanticLabel: label,
      excludeFromSemantics: label == null,
      frameBuilder: (_, child, frame, now) => now
          ? child
          : AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              duration: const Duration(milliseconds: 320),
              child: child,
            ),
      errorBuilder: (_, _, _) => ground(),
    );
  }
}

/// Everything that was taken, in small; a tap opens it.
class MediaStrip extends StatelessWidget {
  const MediaStrip(this.shots, {super.key});

  final List<Shot> shots;

  Future<void> _open(BuildContext context, Shot s) async {
    final url = s.url;
    if (!s.isVideo) return context.openField<void>(_Full(s));
    if (url == null) return;
    // The phone plays the video itself.
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 84,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: shots.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (_, i) {
        final s = shots[i];
        return Tap(
          key: Key('media_$i'),
          label: s.isVideo
              ? context.l('Video', 'فيديو')
              : context.l('Photo', 'صورة'),
          onTap: () => _open(context, s),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(width: 66, child: Picture(s)),
          ),
        );
      },
    ),
  );
}

class _Full extends StatelessWidget {
  const _Full(this.shot);

  final Shot shot;

  @override
  Widget build(BuildContext context) => Ground(
    child: Stack(
      children: [
        Positioned.fill(
          child: InteractiveViewer(
            maxScale: 5,
            child: Picture(
              shot,
              fit: BoxFit.contain,
              label: context.l('Photo', 'صورة'),
            ),
          ),
        ),
        PositionedDirectional(
          top: MediaQuery.paddingOf(context).top + 10,
          start: 10,
          child: IconBtn(
            'close',
            key: const Key('media_close'),
            label: context.l('Close', 'إغلاق'),
            size: 28,
            color: AppColors.bright,
            onTap: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    ),
  );
}
