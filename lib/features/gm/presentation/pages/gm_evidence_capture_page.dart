import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../i18n/gm_strings.dart';
import '../../models/gm_models.dart';
import '../widgets/gm_scaffold_bg.dart';

/// Photo Evidence / Camera capture screen matching Page 7 of the design PDF.
/// Auto-stamps timestamp and GPS location, supports camera or gallery mock upload,
/// and optional note before submitting.
class GmEvidenceCapturePage extends StatefulWidget {
  const GmEvidenceCapturePage({
    super.key,
    required this.locationLabel,
    required this.localeController,
    this.photoRequired = true,
  });

  final String locationLabel;
  final LocaleController localeController;
  final bool photoRequired;

  @override
  State<GmEvidenceCapturePage> createState() => _GmEvidenceCapturePageState();
}

class _GmEvidenceCapturePageState extends State<GmEvidenceCapturePage> {
  bool _flashOn = false;
  bool _frontCamera = false;
  bool _captured = false;
  bool _shutterFlash = false;
  bool _busy = false;
  bool _cameraLoading = true;
  String? _cameraError;
  String _source = 'camera';
  DateTime? _capturedAt;
  Uint8List? _imageBytes;
  CameraController? _camera;
  List<CameraDescription> _cameras = const [];
  final TextEditingController _noteController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  static const String _mockCoordinates = '21.3549° N, 39.9841° E';

  bool get _ar => widget.localeController.textDirection == TextDirection.rtl;

  String _t(String en, String ar) => _ar ? ar : en;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  @override
  void dispose() {
    _camera?.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    if (!mounted) return;
    setState(() {
      _cameraLoading = true;
      _cameraError = null;
    });
    final previous = _camera;
    if (previous != null) {
      setState(() => _camera = null);
      await previous.dispose();
    }
    try {
      if (_cameras.isEmpty) {
        _cameras = await availableCameras();
      }
      if (_cameras.isEmpty) {
        throw CameraException('noCamera', 'No camera found on this device.');
      }
      final wanted = _frontCamera
          ? CameraLensDirection.front
          : CameraLensDirection.back;
      final description = _cameras.firstWhere(
        (c) => c.lensDirection == wanted,
        orElse: () => _cameras.first,
      );
      final controller = CameraController(
        description,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _camera = controller;
        _cameraLoading = false;
        _flashOn = false;
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _cameraError = e.description ?? e.code;
        _cameraLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _cameraError = e.toString();
        _cameraLoading = false;
      });
    }
  }

  Future<void> _toggleFlash() async {
    final next = !_flashOn;
    setState(() => _flashOn = next);
    try {
      await _camera?.setFlashMode(next ? FlashMode.torch : FlashMode.off);
    } catch (_) {
      // Torch is not available on every device / browser.
    }
  }

  Future<void> _shoot() async {
    final cam = _camera;
    if (cam == null || !cam.value.isInitialized || _busy) return;
    setState(() {
      _busy = true;
      _shutterFlash = true;
    });
    try {
      final file = await cam.takePicture();
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _imageBytes = bytes;
        _captured = true;
        _source = 'camera';
        _capturedAt = DateTime.now();
      });
    } catch (_) {
      if (mounted) {
        showGmToast(
          context,
          _t('Could not take the photo. Try again.',
              'تعذّر التقاط الصورة. حاول مرة أخرى.'),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        Future<void>.delayed(const Duration(milliseconds: 160), () {
          if (mounted) setState(() => _shutterFlash = false);
        });
      }
    }
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 2400,
        imageQuality: 88,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _imageBytes = bytes;
        _captured = true;
        _source = source == ImageSource.camera ? 'camera' : 'gallery';
        _capturedAt = DateTime.now();
      });
    } catch (_) {
      if (mounted) {
        showGmToast(
          context,
          _t('Could not open the photo source.', 'تعذّر فتح مصدر الصورة.'),
        );
      }
    }
  }

  void _retake() {
    setState(() {
      _captured = false;
      _imageBytes = null;
      _capturedAt = null;
    });
  }

  Widget _buildViewfinder() {
    final cam = _camera;
    final Widget layer;
    if (_captured && _imageBytes != null) {
      layer = Image.memory(
        _imageBytes!,
        key: const ValueKey('captured'),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    } else if (cam != null && cam.value.isInitialized) {
      final ratio = cam.value.aspectRatio;
      layer = SizedBox.expand(
        key: const ValueKey('live'),
        child: ClipRect(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: 1000 * ratio,
              height: 1000,
              child: CameraPreview(cam),
            ),
          ),
        ),
      );
    } else {
      layer = Stack(
        key: const ValueKey('fallback'),
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _ArafatTentScenePainter(flashBoost: false)),
          Container(color: const Color(0x99050811)),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: _cameraLoading
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 30,
                          height: 30,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.6,
                            color: GmColors.sky,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _t('Starting camera…', 'جارٍ تشغيل الكاميرا…'),
                          style: const TextStyle(
                            color: GmColors.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.no_photography_outlined,
                          color: GmColors.amber,
                          size: 38,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _t(
                            'Camera access is needed to take the photo.',
                            'الوصول إلى الكاميرا مطلوب لالتقاط الصورة.',
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: GmColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _t(
                            'Allow the camera in your browser or phone settings, then try again.',
                            'اسمح بالكاميرا من إعدادات المتصفح أو الهاتف ثم أعد المحاولة.',
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: GmColors.textMuted,
                            fontSize: 12.5,
                          ),
                        ),
                        if (_cameraError != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            _cameraError!,
                            key: const Key('evidence_camera_error'),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: GmColors.textDim,
                              fontSize: 11,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        FilledButton(
                          key: const Key('evidence_retry_camera_button'),
                          onPressed: _initCamera,
                          style: FilledButton.styleFrom(
                            backgroundColor: GmColors.sky,
                            foregroundColor: const Color(0xFF04111F),
                          ),
                          child: Text(_t('Try again', 'إعادة المحاولة')),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          key: const Key('evidence_phone_camera_button'),
                          onPressed: () => _pick(ImageSource.camera),
                          child: Text(
                            _t('Open phone camera', 'فتح كاميرا الهاتف'),
                            style: const TextStyle(color: GmColors.sky),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          switchInCurve: Curves.easeOutCubic,
          child: layer,
        ),
        IgnorePointer(
          child: AnimatedOpacity(
            opacity: _shutterFlash ? 0.85 : 0.0,
            duration: Duration(milliseconds: _shutterFlash ? 40 : 220),
            child: Container(color: Colors.white),
          ),
        ),
      ],
    );
  }

  void _submit() {
    final evidence = GmEvidence(
      id: 'ev-${DateTime.now().millisecondsSinceEpoch}',
      capturedAt: _capturedAt ?? DateTime.now(),
      locationLabel: widget.locationLabel,
      coordinates: _mockCoordinates,
      source: _source,
      imageBytes: _imageBytes,
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
    );
    Navigator.of(context).pop(evidence);
  }

  String _formatStamp(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    final mo = dt.month.toString().padLeft(2, '0');
    return '$dd/$mo/${dt.year} · $hh:$mm AST';
  }

  @override
  Widget build(BuildContext context) {
    final s = GmStrings.of(widget.localeController.locale);
    final stampTime = _capturedAt ?? DateTime.now();

    return Directionality(
      textDirection: widget.localeController.textDirection,
      child: Scaffold(
        backgroundColor: const Color(0xFF04070E),
        body: SafeArea(
          child: Column(
            children: [
              // Top bar: Close X + "Photo required to finish" pill
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                child: Row(
                  children: [
                    InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF141B29),
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          color: GmColors.textPrimary,
                          size: 22,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0E2336),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: GmColors.sky.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.photo_camera_outlined,
                                color: GmColors.sky,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  widget.photoRequired
                                      ? s.photoRequiredToFinish
                                      : s.photoOptionalBadge,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: GmColors.sky,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 52),
                  ],
                ),
              ),

              // Viewfinder
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Stylized Arafat tents preview matching Page 7
                        _buildViewfinder(),
                        // 3x3 Grid & Amber corner focus brackets
                        if (!_captured && _camera != null)
                          const CustomPaint(
                            painter: _CameraGridBracketPainter(),
                          ),
                        // Auto-stamped GPS & Time overlay
                        Positioned(
                          left: 14,
                          right: 14,
                          bottom: 14,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xB3060C16),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: GmColors.sky.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.gps_fixed_rounded,
                                  size: 15,
                                  color: GmColors.emerald,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${widget.locationLabel} · $_mockCoordinates',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: GmColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${_formatStamp(stampTime)} · ${s.autoStamped}',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: GmColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Bottom Controls or Post-capture Review
              if (!_captured) ...[
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Flash toggle
                    InkWell(
                      onTap: _toggleFlash,
                      borderRadius: BorderRadius.circular(28),
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _flashOn
                              ? GmColors.amber.withValues(alpha: 0.22)
                              : const Color(0xFF161E2D),
                          border: _flashOn
                              ? Border.all(color: GmColors.amber)
                              : null,
                        ),
                        child: Icon(
                          _flashOn
                              ? Icons.flash_on_rounded
                              : Icons.flash_off_rounded,
                          color: _flashOn
                              ? GmColors.amber
                              : GmColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 34),
                    // Shutter button
                    GestureDetector(
                      key: const Key('evidence_shutter_button'),
                      onTap: _shoot,
                      child: Container(
                        width: 78,
                        height: 78,
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3.5),
                        ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 140),
                          curve: Curves.easeOut,
                          margin: EdgeInsets.all(_busy ? 9.0 : 0.0),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 34),
                    // Switch camera
                    InkWell(
                      onTap: () {
                        setState(() => _frontCamera = !_frontCamera);
                        _initCamera();
                      },
                      borderRadius: BorderRadius.circular(28),
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF161E2D),
                        ),
                        child: Icon(
                          Icons.swap_horiz_rounded,
                          color: _frontCamera
                              ? GmColors.sky
                              : GmColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                // Upload from gallery pill
                InkWell(
                  key: const Key('evidence_gallery_button'),
                  onTap: () => _pick(ImageSource.gallery),
                  borderRadius: BorderRadius.circular(26),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF161D2B),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: const Color(0x28CBD5E1),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.photo_library_outlined,
                          color: GmColors.purple,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          s.uploadFromGallery,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: GmColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ] else ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                  child: Column(
                    children: [
                      TextField(
                        controller: _noteController,
                        style: const TextStyle(
                          color: GmColors.textPrimary,
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          hintText: s.evidenceNoteHint,
                          hintStyle: const TextStyle(color: GmColors.textMuted),
                          filled: true,
                          fillColor: const Color(0xFF111A2B),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: GmColors.cardBorder,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: GmColors.cardBorder,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: GmColors.sky),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _retake,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: GmColors.textSecondary,
                                side: const BorderSide(
                                  color: GmColors.cardBorder,
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(s.retake),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: FilledButton(
                              key: const Key('evidence_submit_button'),
                              onPressed: _submit,
                              style: FilledButton.styleFrom(
                                backgroundColor: GmColors.sky,
                                foregroundColor: const Color(0xFF04111F),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                s.submitEvidence,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ArafatTentScenePainter extends CustomPainter {
  const _ArafatTentScenePainter({required this.flashBoost});

  final bool flashBoost;

  @override
  void paint(Canvas canvas, Size size) {
    // Dusk sky gradient
    final skyRect = Rect.fromLTWH(0, 0, size.width, size.height * 0.58);
    canvas.drawRect(
      skyRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: flashBoost
              ? const [
                  Color(0xFF1F3252),
                  Color(0xFF3A5278),
                  Color(0xFFA0866B),
                ]
              : const [
                  Color(0xFF15223B),
                  Color(0xFF283A5C),
                  Color(0xFF7A6858),
                ],
        ).createShader(skyRect),
    );

    // Desert ground
    final groundRect = Rect.fromLTWH(
      0,
      size.height * 0.58,
      size.width,
      size.height * 0.42,
    );
    canvas.drawRect(
      groundRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF33291E), Color(0xFF241C14)],
        ).createShader(groundRect),
    );

    // Stylized Arafat tents
    _drawTent(canvas, size.width * 0.16, size.height * 0.65, 118, 128);
    _drawTent(canvas, size.width * 0.49, size.height * 0.60, 100, 96);
    _drawTent(canvas, size.width * 0.78, size.height * 0.64, 124, 122);
    _drawTent(canvas, size.width * 0.30, size.height * 0.62, 64, 62);
    _drawTent(canvas, size.width * 0.90, size.height * 0.62, 62, 60);
  }

  void _drawTent(
    Canvas canvas,
    double cx,
    double baseY,
    double w,
    double h,
  ) {
    final leftPath = Path()
      ..moveTo(cx, baseY - h)
      ..lineTo(cx - w / 2, baseY)
      ..lineTo(cx, baseY)
      ..close();
    final rightPath = Path()
      ..moveTo(cx, baseY - h)
      ..lineTo(cx + w / 2, baseY)
      ..lineTo(cx, baseY)
      ..close();
    final doorPath = Path()
      ..moveTo(cx, baseY - h * 0.42)
      ..lineTo(cx - w * 0.11, baseY)
      ..lineTo(cx + w * 0.11, baseY)
      ..close();

    canvas.drawPath(leftPath, Paint()..color = const Color(0xFFE6E1D3));
    canvas.drawPath(rightPath, Paint()..color = const Color(0xFFC7C0AE));
    canvas.drawPath(doorPath, Paint()..color = const Color(0xFF252019));
  }

  @override
  bool shouldRepaint(covariant _ArafatTentScenePainter oldDelegate) =>
      oldDelegate.flashBoost != flashBoost;
}

class _CameraGridBracketPainter extends CustomPainter {
  const _CameraGridBracketPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..strokeWidth = 0.8;

    // 3x3 rule of thirds
    canvas.drawLine(
      Offset(size.width / 3, 0),
      Offset(size.width / 3, size.height),
      gridPaint,
    );
    canvas.drawLine(
      Offset(size.width * 2 / 3, 0),
      Offset(size.width * 2 / 3, size.height),
      gridPaint,
    );
    canvas.drawLine(
      Offset(0, size.height / 3),
      Offset(size.width, size.height / 3),
      gridPaint,
    );
    canvas.drawLine(
      Offset(0, size.height * 2 / 3),
      Offset(size.width, size.height * 2 / 3),
      gridPaint,
    );

    // 4 amber corner brackets
    final bracketPaint = Paint()
      ..color = GmColors.amber
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    const padX = 32.0;
    const padY = 44.0;
    const armX = 40.0;
    const armY = 70.0;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(padX, padY + armY)
        ..lineTo(padX, padY)
        ..lineTo(padX + armX, padY),
      bracketPaint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - padX - armX, padY)
        ..lineTo(size.width - padX, padY)
        ..lineTo(size.width - padX, padY + armY),
      bracketPaint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(padX, size.height - padY - armY)
        ..lineTo(padX, size.height - padY)
        ..lineTo(padX + armX, size.height - padY),
      bracketPaint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - padX - armX, size.height - padY)
        ..lineTo(size.width - padX, size.height - padY)
        ..lineTo(size.width - padX, size.height - padY - armY),
      bracketPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
