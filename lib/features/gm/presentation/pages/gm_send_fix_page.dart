import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../i18n/gm_strings.dart';
import '../../models/gm_models.dart';
import '../../state/gm_controller.dart';
import '../widgets/gm_motion.dart';
import '../widgets/gm_scaffold_bg.dart';
import 'gm_evidence_capture_page.dart';

/// Sends a solved issue for the GPM's approval: a photo of the fixed state
/// (required), a short video and a note (both optional). Pops with true once
/// the issue is in review.
class GmSendFixPage extends StatefulWidget {
  const GmSendFixPage({
    super.key,
    required this.issueId,
    required this.controller,
    required this.localeController,
    this.captureEvidence,
    this.pickVideo,
  });

  final String issueId;
  final GmController controller;
  final LocaleController localeController;

  /// Opens the camera and returns the photo; tests inject a fake.
  final Future<GmEvidence?> Function(BuildContext context, String location)?
  captureEvidence;

  /// Records or picks the video; tests inject a fake.
  final Future<XFile?> Function()? pickVideo;

  @override
  State<GmSendFixPage> createState() => _GmSendFixPageState();
}

class _GmSendFixPageState extends State<GmSendFixPage> {
  static const _maxPhotos = 3;

  final _note = TextEditingController();
  final List<GmEvidence> _photos = [];
  GmEvidence? _video;
  bool _photoMissing = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  GmStrings get _s => GmStrings.of(widget.localeController.locale);

  Future<void> _addPhoto(String location) async {
    final capture = widget.captureEvidence;
    final photo = capture != null
        ? await capture(context, location)
        : await Navigator.of(context).push<GmEvidence>(
            gmRoute<GmEvidence>(
              GmEvidenceCapturePage(
                locationLabel: location,
                localeController: widget.localeController,
              ),
            ),
          );
    if (photo == null || !mounted) return;
    setState(() {
      _photos.add(photo);
      _photoMissing = false;
      final note = photo.note;
      if (note != null && _note.text.trim().isEmpty) _note.text = note;
    });
  }

  Future<void> _addVideo(String location) async {
    try {
      final pick = widget.pickVideo;
      final file = pick != null
          ? await pick()
          : await ImagePicker().pickVideo(
              source: ImageSource.camera,
              maxDuration: const Duration(seconds: 10),
            );
      if (file == null || !mounted) return;
      final now = DateTime.now();
      setState(
        () => _video = GmEvidence(
          id: 'vid-${now.microsecondsSinceEpoch}',
          capturedAt: now,
          locationLabel: location,
          coordinates: '',
          source: 'camera',
          isVideo: true,
        ),
      );
    } catch (_) {
      if (mounted) showGmToast(context, _s.videoFailed);
    }
  }

  void _send() {
    if (_photos.isEmpty) {
      setState(() => _photoMissing = true);
      return;
    }
    final sent = widget.controller.submitForReview(
      issueId: widget.issueId,
      evidences: [..._photos, ?_video],
      note: _note.text,
    );
    if (sent) Navigator.of(context).pop(true);
  }

  Widget _label(String text, String hint, {bool warn = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 10, top: 24),
    child: Row(
      children: [
        Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: GmColors.textPrimary,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          hint,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: warn ? FontWeight.w700 : FontWeight.w500,
            color: warn ? GmColors.coral : GmColors.textMuted,
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([widget.controller, widget.localeController]),
      builder: (context, _) {
        final issue = widget.controller.issueById(widget.issueId);
        if (issue == null) return const Scaffold(body: SizedBox.shrink());
        final s = _s;
        final location = '${issue.campName} · ${issue.areaName}';
        return Directionality(
          textDirection: widget.localeController.textDirection,
          child: Scaffold(
            backgroundColor: GmColors.bgBottom,
            body: GmHudBackground(
              child: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  children: [
                    GmTopBar(
                      localeController: widget.localeController,
                      unreadAnnouncements:
                          widget.controller.unreadAnnouncementsCount,
                      onOpenAnnouncements: () {},
                      leadingBackLabel: s.issueDetails,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      s.sendForApproval,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: GmColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.isAr ? issue.titleAr : issue.title,
                      style: const TextStyle(
                        fontSize: 14,
                        color: GmColors.textSecondary,
                      ),
                    ),
                    _label(
                      s.fixedStateLabel,
                      s.requiredShort,
                      warn: _photoMissing,
                    ),
                    SizedBox(
                      height: 118,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (final photo in _photos)
                            GmEvidenceTile(
                              evidence: photo,
                              removeLabel: s.removeLabel,
                              onRemove: () =>
                                  setState(() => _photos.remove(photo)),
                            ),
                          if (_photos.length < _maxPhotos)
                            _AddTile(
                              key: const Key('fix_add_photo'),
                              icon: Icons.add_a_photo_outlined,
                              label: s.addPhoto,
                              color: _photoMissing
                                  ? GmColors.coral
                                  : GmColors.sky,
                              onTap: () => _addPhoto(location),
                            ),
                        ],
                      ),
                    ),
                    _label(s.isAr ? 'فيديو' : 'Video', s.optionalShort),
                    if (_video == null)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: SizedBox(
                          height: 74,
                          child: _AddTile(
                            key: const Key('fix_add_video'),
                            icon: Icons.videocam_outlined,
                            label: s.addVideo,
                            color: GmColors.sky,
                            onTap: () => _addVideo(location),
                          ),
                        ),
                      )
                    else
                      Row(
                        children: [
                          const Icon(
                            Icons.check_circle_outline_rounded,
                            color: GmColors.emerald,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              s.videoAdded,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: GmColors.textPrimary,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: s.removeLabel,
                            onPressed: () => setState(() => _video = null),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: GmColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 24),
                    TextField(
                      key: const Key('fix_note_field'),
                      controller: _note,
                      maxLines: 3,
                      style: const TextStyle(
                        color: GmColors.textPrimary,
                        fontSize: 15,
                      ),
                      decoration: InputDecoration(
                        hintText: s.fixNoteHint,
                        hintStyle: const TextStyle(color: GmColors.textMuted),
                        filled: true,
                        fillColor: const Color(0xFF101C30),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: GmColors.cardBorder,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('fix_send_button'),
                        onPressed: _send,
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: Text(
                          s.sendForApproval,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: _photos.isEmpty
                              ? GmColors.emerald.withValues(alpha: 0.35)
                              : GmColors.emerald,
                          foregroundColor: const Color(0xFF031912),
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
      },
    );
  }
}

/// A photo or video of the fixed state; sample entries have no image.
class GmEvidenceTile extends StatelessWidget {
  const GmEvidenceTile({
    super.key,
    required this.evidence,
    this.onRemove,
    this.removeLabel,
  });

  final GmEvidence evidence;
  final VoidCallback? onRemove;
  final String? removeLabel;

  @override
  Widget build(BuildContext context) {
    final bytes = evidence.imageBytes;
    return Container(
      width: 118,
      height: 118,
      margin: const EdgeInsetsDirectional.only(end: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: const Color(0xFF101C30),
        image: bytes == null
            ? null
            : DecorationImage(image: MemoryImage(bytes), fit: BoxFit.cover),
      ),
      child: Stack(
        children: [
          if (bytes == null)
            Center(
              child: Icon(
                evidence.isVideo
                    ? Icons.videocam_outlined
                    : Icons.photo_camera_back_outlined,
                color: GmColors.sky,
                size: 28,
              ),
            ),
          if (onRemove != null)
            PositionedDirectional(
              top: 0,
              end: 0,
              child: IconButton(
                tooltip: removeLabel,
                onPressed: onRemove,
                icon: const CircleAvatar(
                  radius: 13,
                  backgroundColor: Color(0xCC04070E),
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: GmColors.textPrimary,
                  ),
                ),
                color: GmColors.textPrimary,
              ),
            ),
        ],
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: 118,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
