import 'dart:async';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/lang.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_icon.dart';
import '../../../core/ui/motion.dart';
import '../../../core/ui/parts.dart';
import '../models/field_models.dart';
import '../widgets/field_scope.dart';
import '../widgets/rows.dart';

/// What the person took and wrote.
class CaptureResult {
  const CaptureResult({
    required this.shots,
    required this.note,
    this.severity,
    this.place = '',
    this.spot = '',
  });

  final List<Shot> shots;
  final String note;
  final Severity? severity;

  /// The id of the chosen place.
  final String place;
  final String spot;
}

/// The camera, then one look before it goes. At least one photo is needed;
/// a video of up to ten seconds is optional.
class CapturePage extends StatefulWidget {
  const CapturePage({
    super.key,
    required this.title,
    required this.place,
    required this.sendLabel,
    required this.send,
    this.severity,
    this.places = const [],
    this.withVideo = true,
  });

  final String title;
  final String place;
  final String sendLabel;

  /// Sends it; the page stays with what was taken until that has worked.
  final Future<bool> Function(CaptureResult result) send;

  /// The places to choose from, if there is more than one.
  final List<Place> places;
  final bool withVideo;

  /// Set for a new report: asks how urgent it is and where.
  final Severity? severity;

  static const maxPhotos = 3;
  static const maxVideo = Duration(seconds: 10);

  /// Opens the phone's own camera or gallery; tests replace it.
  static Future<Shot?> Function({required bool video, required bool camera})
  picker = _pick;

  static Future<Shot?> _pick({
    required bool video,
    required bool camera,
  }) async {
    final source = camera ? ImageSource.camera : ImageSource.gallery;
    if (video) {
      final file = await ImagePicker().pickVideo(
        source: source,
        maxDuration: maxVideo,
      );
      return file == null ? null : Shot.video(await file.readAsBytes());
    }
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 2000,
      imageQuality: 86,
    );
    return file == null ? null : Shot.photo(await file.readAsBytes());
  }

  @override
  State<CapturePage> createState() => _CapturePageState();
}

class _CapturePageState extends State<CapturePage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final _note = TextEditingController(), _spot = TextEditingController();
  late final _flash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  );
  late final _fly = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
    value: 1,
  );
  late final _record = AnimationController(
    vsync: this,
    duration: CapturePage.maxVideo,
    // Counts real seconds, also when the device asks for less motion.
    animationBehavior: AnimationBehavior.preserve,
  );

  List<Shot> _shots = const [];
  Uint8List? _flying;
  CameraController? _camera;
  bool _starting = false;
  bool _failed = false;
  bool _review = false;
  bool _video = false;
  bool _busy = false;
  bool _torch = false;
  bool _sending = false;
  late String _place = widget.places.firstOrNull?.id ?? '';
  int _run = 0;
  late Severity? _severity = widget.severity;

  int get _photos => _shots.where((s) => !s.isVideo).length;
  bool get _hasVideo => _shots.any((s) => s.isVideo);
  bool get _recording => _record.isAnimating;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _record.addStatusListener((s) {
      if (s == AnimationStatus.completed) unawaited(_stopVideo());
    });
    unawaited(_open());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _run++;
    unawaited(_camera?.dispose());
    _flash.dispose();
    _fly.dispose();
    _record.dispose();
    _note.dispose();
    _spot.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      unawaited(_close());
    } else if (state == AppLifecycleState.resumed &&
        _camera == null &&
        !_starting &&
        !_failed &&
        !_review) {
      unawaited(_open());
    }
  }

  Future<void> _open() async {
    final run = ++_run;
    setState(() {
      _starting = true;
      _failed = false;
    });
    CameraController? camera;
    try {
      final all = await availableCameras();
      if (all.isEmpty) throw CameraException('none', 'no camera');
      camera = CameraController(
        all.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.back,
          orElse: () => all.first,
        ),
        ResolutionPreset.high,
        enableAudio: false,
      );
      await camera.initialize();
    } catch (_) {
      await camera?.dispose();
      if (mounted && run == _run) {
        setState(() {
          _starting = false;
          _failed = true;
        });
      }
      return;
    }
    if (!mounted || run != _run) {
      await camera.dispose();
      return;
    }
    setState(() {
      _camera = camera;
      _starting = false;
      _torch = false;
    });
  }

  Future<void> _close() async {
    _run++;
    final camera = _camera;
    _record
      ..stop()
      ..value = 0;
    if (mounted) {
      setState(() {
        _camera = null;
        _starting = false;
        _busy = false;
      });
    }
    await camera?.dispose();
  }

  void _add(Shot shot) {
    setState(() {
      _shots = [..._shots, shot];
      _flying = shot.isVideo ? null : shot.bytes;
    });
    if (!isCalm(context)) _fly.forward(from: 0);
  }

  void _failedShot() => context.say(
    const T('That did not work. Try again.', 'لم ينجح ذلك. حاول مرة أخرى.'),
  );

  Future<void> _send() async {
    final result = CaptureResult(
      shots: _shots,
      note: _note.text,
      severity: _severity,
      place: _place,
      spot: _spot.text,
    );
    setState(() => _sending = true);
    final sent = await context.attempt(() => widget.send(result));
    if (!mounted) return;
    setState(() => _sending = false);
    if (sent == true) Navigator.of(context).pop(result);
  }

  Future<void> _shoot() async {
    final camera = _camera;
    if (_busy) return;
    if (_video) {
      _recording ? await _stopVideo() : await _startVideo();
      return;
    }
    if (_photos >= CapturePage.maxPhotos) return;
    if (camera == null) return _pick(camera: true);
    _busy = true;
    unawaited(HapticFeedback.mediumImpact());
    unawaited(_flash.forward(from: 0));
    try {
      final file = await camera.takePicture();
      final bytes = await file.readAsBytes();
      if (mounted) _add(Shot.photo(bytes));
    } catch (_) {
      if (mounted) _failedShot();
    } finally {
      _busy = false;
    }
  }

  Future<void> _startVideo() async {
    final camera = _camera;
    if (_hasVideo) return;
    if (camera == null) return _pick(camera: true);
    _busy = true;
    try {
      await camera.startVideoRecording();
      if (!mounted) return;
      unawaited(HapticFeedback.mediumImpact());
      setState(() => _record.forward(from: 0));
    } catch (_) {
      if (mounted) _failedShot();
    } finally {
      _busy = false;
    }
  }

  Future<void> _stopVideo() async {
    final camera = _camera;
    _record
      ..stop()
      ..value = 0;
    if (camera == null || !camera.value.isRecordingVideo) return;
    try {
      final file = await camera.stopVideoRecording();
      final bytes = await file.readAsBytes();
      if (mounted) {
        _add(Shot.video(bytes));
        setState(() => _video = false);
      }
    } catch (_) {
      if (mounted) _failedShot();
    }
  }

  Future<void> _pick({required bool camera}) async {
    if (_busy) return;
    if (_video ? _hasVideo : _photos >= CapturePage.maxPhotos) return;
    _busy = true;
    try {
      final shot = await CapturePage.picker(video: _video, camera: camera);
      if (shot != null && mounted) _add(shot);
    } catch (_) {
      if (mounted) _failedShot();
    } finally {
      _busy = false;
    }
  }

  Future<void> _toggleTorch() async {
    final next = !_torch;
    try {
      await _camera?.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (mounted) setState(() => _torch = next);
    } catch (_) {
      // Not every phone or browser has a light.
    }
  }

  void _toReview() {
    setState(() => _review = true);
    unawaited(_close());
  }

  void _toCamera() {
    setState(() => _review = false);
    unawaited(_open());
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_review,
    onPopInvokedWithResult: (done, _) {
      if (!done && !_sending) _toCamera();
    },
    child: Ground(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 520),
        switchInCurve: kEase,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: ScaleTransition(
            scale: Tween(begin: .94, end: 1.0).animate(a),
            child: child,
          ),
        ),
        child: _review
            ? KeyedSubtree(
                key: const ValueKey('review'),
                child: _buildReview(context),
              )
            : KeyedSubtree(
                key: const ValueKey('camera'),
                child: _buildCamera(context),
              ),
      ),
    ),
  );

  // Camera -----------------------------------------------------------------

  Widget _buildCamera(BuildContext context) {
    final l = context.l;
    final full = _video ? _hasVideo : _photos >= CapturePage.maxPhotos;
    return ColoredBox(
      color: const Color(0xFF04070D),
      child: LayoutBuilder(
        builder: (context, box) => Stack(
          children: [
            Column(
              children: [
                Expanded(child: _buildView(context)),
                SafeArea(
                  top: false,
                  child: Column(
                    children: [
                      const SizedBox(height: 6),
                      if (widget.withVideo)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _mode(l('Photo', 'صورة'), false),
                            const SizedBox(width: 26),
                            _mode(l('Video', 'فيديو'), true),
                          ],
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(26, 8, 26, 26),
                        child: Row(
                          children: [
                            Expanded(
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: _Last(
                                  shots: _shots,
                                  onTap: () => _pick(camera: false),
                                ),
                              ),
                            ),
                            _Shutter(
                              video: _video,
                              record: _record,
                              onTap: full ? null : _shoot,
                            ),
                            Expanded(
                              child: Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: _Next(
                                  onTap: _photos > 0 && !_recording
                                      ? _toReview
                                      : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (_flying case final bytes?)
              _Flight(animation: _fly, bytes: bytes, box: box.biggest),
          ],
        ),
      ),
    );
  }

  Widget _mode(String label, bool video) {
    final on = _video == video;
    return Tap(
      key: Key(video ? 'mode_video' : 'mode_photo'),
      selected: on,
      onTap: _recording ? null : () => setState(() => _video = video),
      lightRadius: 50,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: SizedBox(
          height: 44,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: type(
                  16,
                  weight: w600,
                  line: 23,
                  color: on ? AppColors.bright : AppColors.muted,
                ),
              ),
              const SizedBox(height: 3),
              AnimatedContainer(
                duration: const Duration(milliseconds: 320),
                curve: kEase,
                width: on ? 40 : 0,
                height: 2,
                color: AppColors.sky,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildView(BuildContext context) {
    final l = context.l;
    final camera = _camera;
    final top = MediaQuery.paddingOf(context).top;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xFF0A111E)),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 600),
            child: camera != null
                ? _Live(camera, key: ObjectKey(camera))
                : _failed
                ? _NoCamera(onRetry: _open, onPhone: () => _pick(camera: true))
                : const Center(child: Radar(size: 150, fast: true)),
          ),
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, .24, .76, 1],
                  colors: [
                    Color(0xB304070D),
                    Color(0x0004070D),
                    Color(0x0004070D),
                    Color(0x9904070D),
                  ],
                ),
              ),
            ),
          ),
          if (!_failed)
            Positioned.fill(
              top: top + 80,
              bottom: 62,
              left: 26,
              right: 26,
              child: IgnorePointer(child: _Corners(live: camera != null)),
            ),
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _flash,
              builder: (_, _) => ColoredBox(
                color: Colors.white.withValues(
                  alpha: .85 * (1 - Curves.easeOut.transform(_flash.value)),
                ),
              ),
            ),
          ),
          Positioned(
            left: 10,
            right: 10,
            top: top + 10,
            child: Row(
              children: [
                IconBtn(
                  'close',
                  key: const Key('capture_close'),
                  label: l('Close', 'إغلاق'),
                  size: 28,
                  color: AppColors.bright,
                  onTap: () => Navigator.of(context).pop(),
                ),
                Expanded(
                  child: Text(
                    widget.title,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type(20, weight: w600, color: AppColors.bright),
                  ),
                ),
                camera == null
                    ? const SizedBox(width: 44)
                    : IconBtn(
                        'electric',
                        label: l('Flash', 'الفلاش'),
                        color: _torch ? AppColors.amber : AppColors.bright,
                        onTap: _toggleTorch,
                      ),
              ],
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const AppIcon('region', size: 18),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    widget.place,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type(15),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Review -----------------------------------------------------------------

  Widget _buildReview(BuildContext context) {
    final l = context.l;
    return Stack(
      children: [
        SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                child: BackBar(
                  title: widget.title,
                  onBack: _sending ? () {} : _toCamera,
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 140),
                  children: [
                    _buildMedia(l),
                    if (_severity != null) ...[
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          for (final s in Severity.values.reversed)
                            Expanded(child: _severityPick(s)),
                        ],
                      ),
                      if (widget.places.length > 1) _placePick(),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: LineField(
                          fieldKey: const Key('capture_spot'),
                          icon: 'region',
                          hint: context.field.isLive
                              ? l('Where exactly?', 'أين بالضبط؟')
                              : '${widget.place} · ${l('tent?', 'الخيمة؟')}',
                          controller: _spot,
                        ),
                      ),
                    ],
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: LineField(
                        fieldKey: const Key('capture_note'),
                        icon: 'pen',
                        hint: l('Add a note', 'أضف ملاحظة'),
                        controller: _note,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        ActionBar(
          children: [
            Expanded(
              child: Btn(
                key: const Key('capture_send'),
                kind: BtnKind.green,
                icon: 'send',
                turnIcon: true,
                label: widget.sendLabel,
                busy: _sending,
                onTap: _photos == 0 ? null : _send,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMedia(String Function(String, String) l) {
    final room =
        _photos < CapturePage.maxPhotos || widget.withVideo && !_hasVideo;
    return LayoutBuilder(
      builder: (_, box) {
        final w = (box.maxWidth - 16) / 3;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (i, s) in _shots.indexed)
              Reveal(
                key: ObjectKey(s),
                order: i,
                child: _Media(
                  shot: s,
                  width: w,
                  onRemove: () => setState(
                    () => _shots = [
                      for (final x in _shots)
                        if (!identical(x, s)) x,
                    ],
                  ),
                ),
              ),
            if (room)
              Reveal(
                order: _shots.length,
                child: Tap(
                  key: const Key('capture_add'),
                  label: l('Add', 'إضافة'),
                  onTap: _toCamera,
                  child: Container(
                    width: w,
                    height: w * 4 / 3,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0x177DBEF0),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const AppIcon(
                      'camera',
                      size: 36,
                      color: AppColors.skyLight,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _placePick() => Padding(
    padding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final p in widget.places)
          Tap(
            key: Key('capture_place_${p.id}'),
            selected: _place == p.id,
            onTap: () => setState(() => _place = p.id),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              decoration: BoxDecoration(
                color: _place == p.id ? AppColors.sky : const Color(0x177DBEF0),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Text(
                context.t(p.name),
                style: type(
                  15,
                  weight: w500,
                  color: _place == p.id ? AppColors.onAccent : AppColors.soft,
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _severityPick(Severity s) {
    final on = _severity == s;
    return Tap(
      key: Key('severity_${s.name}'),
      selected: on,
      light: s.color,
      lightRadius: 60,
      onTap: () => setState(() => _severity = s),
      child: SizedBox(
        height: 66,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 320),
              curve: kEase,
              width: 27,
              height: 27,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  width: 1.5,
                  color: on ? s.color : s.color.withValues(alpha: 0),
                ),
                boxShadow: [
                  if (on)
                    BoxShadow(
                      color: s.color.withValues(alpha: .45),
                      blurRadius: 18,
                    ),
                ],
              ),
              child: Dot(s.color, size: on ? 13 : 11),
            ),
            const SizedBox(height: 7),
            Text(
              context.t(s.label),
              maxLines: 1,
              style: type(
                14,
                weight: on ? w600 : FontWeight.w400,
                color: on ? AppColors.bright : AppColors.mutedLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Live extends StatelessWidget {
  const _Live(this.camera, {super.key});

  final CameraController camera;

  @override
  Widget build(BuildContext context) {
    // In a browser the video fills its box by itself.
    if (kIsWeb) return SizedBox.expand(child: camera.buildPreview());
    // Phones report the sensor lying down; the preview turns it upright.
    final ratio = camera.value.aspectRatio;
    final upright = MediaQuery.orientationOf(context) == Orientation.portrait;
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: 1000 * (upright ? 1 / ratio : ratio),
          height: 1000,
          child: CameraPreview(camera),
        ),
      ),
    );
  }
}

/// The corners of the view close in when the picture is there.
class _Corners extends StatelessWidget {
  const _Corners({required this.live});

  final bool live;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: live ? 1 : .3),
    duration: const Duration(milliseconds: 900),
    curve: live ? Curves.easeOutBack : kEase,
    builder: (_, v, _) => CustomPaint(painter: _CornerPainter(v)),
  );
}

class _CornerPainter extends CustomPainter {
  const _CornerPainter(this.v);

  final double v;

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).inflate(14 * (1 - v));
    const r = 16.0, len = 42.0;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = AppColors.skyLight.withValues(alpha: v.clamp(0, 1));
    for (final (x, y, dx, dy) in [
      (box.left, box.top, 1.0, 1.0),
      (box.right, box.top, -1.0, 1.0),
      (box.left, box.bottom, 1.0, -1.0),
      (box.right, box.bottom, -1.0, -1.0),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(x, y + dy * len)
          ..lineTo(x, y + dy * r)
          ..quadraticBezierTo(x, y, x + dx * r, y)
          ..lineTo(x + dx * len, y),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_CornerPainter old) => old.v != v;
}

class _NoCamera extends StatelessWidget {
  const _NoCamera({required this.onRetry, required this.onPhone});

  final VoidCallback onRetry;
  final VoidCallback onPhone;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(30, 70, 30, 40),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Disc('camera', color: AppColors.amber, size: 96),
            const SizedBox(height: 10),
            Text(
              context.l('Allow the camera', 'اسمح بالكاميرا'),
              textAlign: TextAlign.center,
              style: type(20, weight: w600),
            ),
            const SizedBox(height: 20),
            Btn(
              key: const Key('camera_retry'),
              label: context.l('Try again', 'إعادة المحاولة'),
              onTap: onRetry,
            ),
            const SizedBox(height: 10),
            Btn(
              key: const Key('camera_phone'),
              kind: BtnKind.soft,
              softColor: AppColors.skyPale,
              label: context.l('Open phone camera', 'فتح كاميرا الهاتف'),
              onTap: onPhone,
            ),
          ],
        ),
      ),
    ),
  );
}

/// The gallery, or the last picture with how many there are.
class _Last extends StatelessWidget {
  const _Last({required this.shots, required this.onTap});

  final List<Shot> shots;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final last = shots.lastOrNull;
    return Tap(
      key: const Key('gallery'),
      label: context.l('Gallery', 'المعرض'),
      onTap: onTap,
      child: SizedBox.square(
        dimension: 60,
        child: last == null
            ? const Center(
                child: AppIcon('gallery', size: 30, color: AppColors.soft),
              )
            : Stack(
                clipBehavior: Clip.none,
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: last.image == null
                        ? const ColoredBox(
                            color: Color(0xFF14243A),
                            child: Center(child: AppIcon('film')),
                          )
                        : Image(image: last.image!, fit: BoxFit.cover),
                  ),
                  PositionedDirectional(
                    top: -7,
                    end: -7,
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey(shots.length),
                      tween: Tween(begin: 1.7, end: 1),
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutBack,
                      builder: (_, v, child) =>
                          Transform.scale(scale: v, child: child),
                      child: Container(
                        width: 23,
                        height: 23,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.sky,
                        ),
                        child: Text(
                          '${shots.length}',
                          style: figure(
                            13,
                            weight: FontWeight.w700,
                            color: AppColors.onAccent,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _Shutter extends StatelessWidget {
  const _Shutter({
    required this.video,
    required this.record,
    required this.onTap,
  });

  final bool video;
  final AnimationController record;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tap(
    key: const Key('shutter'),
    label: video
        ? context.l('Record', 'تسجيل')
        : context.l('Take photo', 'التقاط صورة'),
    onTap: onTap,
    scale: .9,
    light: Colors.white,
    child: AnimatedOpacity(
      duration: const Duration(milliseconds: 260),
      opacity: onTap == null ? .35 : 1,
      child: AnimatedBuilder(
        animation: record,
        builder: (_, _) {
          final on = record.isAnimating;
          return CustomPaint(
            painter: _ShutterRing(record.value),
            child: SizedBox.square(
              dimension: 84,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  curve: kEase,
                  width: on ? 32 : 66,
                  height: on ? 32 : 66,
                  decoration: BoxDecoration(
                    color: video ? AppColors.red : AppColors.bright,
                    borderRadius: BorderRadius.circular(on ? 9 : 33),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _ShutterRing extends CustomPainter {
  const _ShutterRing(this.v);

  final double v;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.width / 2 - 1.5;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(
      c,
      r,
      p..color = AppColors.text.withValues(alpha: v > 0 ? .3 : .88),
    );
    if (v > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -math.pi / 2,
        math.pi * 2 * v,
        false,
        p
          ..strokeCap = StrokeCap.round
          ..color = AppColors.red,
      );
    }
  }

  @override
  bool shouldRepaint(_ShutterRing old) => old.v != v;
}

class _Next extends StatelessWidget {
  const _Next({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final on = onTap != null;
    return IgnorePointer(
      ignoring: !on,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 260),
        opacity: on ? 1 : 0,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 480),
          curve: Curves.easeOutBack,
          scale: on ? 1 : .5,
          child: ExcludeSemantics(
            excluding: !on,
            child: Tap(
              key: const Key('capture_next'),
              label: context.l('Next', 'التالي'),
              onTap: onTap,
              light: Colors.white,
              child: Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.sky,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.sky.withValues(alpha: .45),
                      blurRadius: 28,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const AppIcon(
                  'chevron',
                  size: 30,
                  turn: true,
                  color: AppColors.onAccent,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The new picture flies from the view into its corner.
class _Flight extends StatelessWidget {
  const _Flight({
    required this.animation,
    required this.bytes,
    required this.box,
  });

  final Animation<double> animation;
  final Uint8List bytes;
  final Size box;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final bottom = 41 + MediaQuery.paddingOf(context).bottom;
    final from = Rect.fromLTWH(0, 0, box.width, box.height - 170);
    final to = Rect.fromLTWH(
      rtl ? box.width - 86 : 26,
      box.height - bottom - 60,
      60,
      60,
    );
    return AnimatedBuilder(
      animation: animation,
      child: Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true),
      builder: (_, child) {
        if (animation.value == 1) return const SizedBox();
        final v = Curves.easeInOutCubic.transform(animation.value);
        return Positioned.fromRect(
          rect: Rect.lerp(from, to, v)!,
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16 + 14 * (1 - v)),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class _Media extends StatelessWidget {
  const _Media({
    required this.shot,
    required this.width,
    required this.onRemove,
  });

  final Shot shot;
  final double width;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: width * 4 / 3,
    child: Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: shot.image == null
              ? const ColoredBox(
                  color: Color(0xFF14243A),
                  child: Center(
                    child: AppIcon('film', size: 34, color: AppColors.skyLight),
                  ),
                )
              : Image(image: shot.image!, fit: BoxFit.cover),
        ),
        PositionedDirectional(
          top: 0,
          end: 0,
          child: Tap(
            key: const Key('capture_remove'),
            label: context.l('Remove', 'إزالة'),
            onTap: onRemove,
            scale: .84,
            lightRadius: 40,
            child: SizedBox.square(
              dimension: 44,
              child: Center(
                child: Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.sheet,
                  ),
                  child: const AppIcon('close', size: 18),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
