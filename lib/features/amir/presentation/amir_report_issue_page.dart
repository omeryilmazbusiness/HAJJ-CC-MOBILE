import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/app_locale.dart';
import '../../gm/i18n/gm_strings.dart';
import '../../gm/models/gm_models.dart';
import '../../gm/presentation/pages/gm_evidence_capture_page.dart';
import '../../gm/presentation/widgets/gm_motion.dart';
import '../../gm/presentation/widgets/gm_scaffold_bg.dart';
import '../../gm/state/gm_controller.dart';
import '../i18n/amir_strings.dart';

/// "Report an issue" form of the Amir field screen: what and where, the
/// severity, and an evidence photo (required) taken with the shared camera
/// screen. Sending adds the issue to the camp's list for the Camp Manager
/// (mock) and pops with the new [GmIssue].
class AmirReportIssuePage extends StatefulWidget {
  const AmirReportIssuePage({
    super.key,
    required this.controller,
    required this.localeController,
    this.captureEvidence,
  });

  final GmController controller;
  final LocaleController localeController;

  /// Opens the camera and returns the photo; tests inject a fake.
  final Future<GmEvidence?> Function(BuildContext context, String location)?
  captureEvidence;

  @override
  State<AmirReportIssuePage> createState() => _AmirReportIssuePageState();
}

class _AmirReportIssuePageState extends State<AmirReportIssuePage> {
  final _title = TextEditingController();
  final _where = TextEditingController();
  final _details = TextEditingController();
  GmIssueSeverity _severity = GmIssueSeverity.normal;
  GmEvidence? _evidence;
  bool _titleMissing = false;
  bool _photoMissing = false;

  @override
  void initState() {
    super.initState();
    _where.text = widget.controller.viewer.blockName ?? '';
  }

  @override
  void dispose() {
    _title.dispose();
    _where.dispose();
    _details.dispose();
    super.dispose();
  }

  String get _location {
    final v = widget.controller.viewer;
    final where = _where.text.trim();
    return [
      v.singleCamp,
      if (where.isNotEmpty) where,
    ].whereType<String>().join(' · ');
  }

  Future<void> _takePhoto() async {
    final capture = widget.captureEvidence;
    final GmEvidence? evidence;
    if (capture != null) {
      evidence = await capture(context, _location);
    } else {
      evidence = await Navigator.of(context).push<GmEvidence>(
        gmRoute<GmEvidence>(
          GmEvidenceCapturePage(
            locationLabel: _location,
            localeController: widget.localeController,
          ),
        ),
      );
    }
    if (evidence != null && mounted) {
      setState(() {
        _evidence = evidence;
        _photoMissing = false;
      });
    }
  }

  void _submit() {
    final titleMissing = _title.text.trim().isEmpty;
    final photoMissing = _evidence == null;
    if (titleMissing || photoMissing) {
      setState(() {
        _titleMissing = titleMissing;
        _photoMissing = photoMissing;
      });
      return;
    }
    final issue = widget.controller.reportIssue(
      title: _title.text,
      description: _details.text,
      severity: _severity,
      areaName: _where.text,
      evidence: _evidence,
    );
    if (issue != null) Navigator.of(context).pop(issue);
  }

  InputDecoration _decoration(String hint, {String? error}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: GmColors.textDim),
      errorText: error,
      filled: true,
      fillColor: const Color(0xFF101C30),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: GmColors.cardBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: GmColors.cardBorder),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8, top: 18),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
        color: GmColors.textSecondary,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.localeController,
      builder: (context, _) {
        final s = GmStrings.of(widget.localeController.locale);
        final a = AmirStrings.of(widget.localeController.locale);
        const input = TextStyle(color: GmColors.textPrimary, fontSize: 15);
        final evidence = _evidence;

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
                      leadingBackLabel: a.navReports,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      a.newReportTitle,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: GmColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _location,
                      style: const TextStyle(
                        fontSize: 13,
                        color: GmColors.textMuted,
                      ),
                    ),
                    _label(a.whatHappened),
                    TextField(
                      key: const Key('amir_report_title_field'),
                      controller: _title,
                      style: input,
                      onChanged: (_) {
                        if (_titleMissing) {
                          setState(() => _titleMissing = false);
                        }
                      },
                      decoration: _decoration(
                        a.titleHint,
                        error: _titleMissing ? a.requiredField : null,
                      ),
                    ),
                    _label(a.whereLabel),
                    TextField(
                      key: const Key('amir_report_where_field'),
                      controller: _where,
                      style: input,
                      onChanged: (_) => setState(() {}),
                      decoration: _decoration(a.whereHint),
                    ),
                    _label(a.severityLabel),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final sev in GmIssueSeverity.values)
                          ChoiceChip(
                            key: Key('amir_report_severity_${sev.name}'),
                            label: Text(s.severityLabel(sev)),
                            selected: _severity == sev,
                            onSelected: (_) => setState(() => _severity = sev),
                            selectedColor: GmColors.severityColor(sev)
                                .withValues(alpha: 0.3),
                            backgroundColor: const Color(0xFF101C30),
                            labelStyle: TextStyle(
                              color: _severity == sev
                                  ? GmColors.textPrimary
                                  : GmColors.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                            side: BorderSide(
                              color: _severity == sev
                                  ? GmColors.severityColor(sev)
                                  : GmColors.cardBorder,
                            ),
                          ),
                      ],
                    ),
                    _label(a.detailsLabel),
                    TextField(
                      key: const Key('amir_report_details_field'),
                      controller: _details,
                      style: input,
                      maxLines: 3,
                      decoration: _decoration(a.detailsHint),
                    ),
                    _label(a.evidenceLabel),
                    GmGlassCard(
                      key: const Key('amir_report_photo_card'),
                      onTap: _takePhoto,
                      borderColor: _photoMissing ? GmColors.coral : null,
                      child: Row(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: const Color(0xFF101C30),
                              image: evidence?.imageBytes == null
                                  ? null
                                  : DecorationImage(
                                      image: MemoryImage(evidence!.imageBytes!),
                                      fit: BoxFit.cover,
                                    ),
                            ),
                            child: evidence?.imageBytes == null
                                ? Icon(
                                    evidence == null
                                        ? Icons.add_a_photo_outlined
                                        : Icons.check_circle_outline_rounded,
                                    color: evidence == null
                                        ? GmColors.sky
                                        : GmColors.emerald,
                                  )
                                : null,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  evidence == null
                                      ? a.addPhoto
                                      : a.photoAttached,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: GmColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  evidence == null
                                      ? (_photoMissing
                                            ? a.photoRequired
                                            : _location)
                                      : '${evidence.locationLabel} · ${a.retakePhoto}',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: _photoMissing
                                        ? GmColors.coral
                                        : GmColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('amir_report_submit_button'),
                        onPressed: _submit,
                        icon: const Icon(Icons.send_rounded),
                        label: Text(
                          a.submitReport,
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
      },
    );
  }
}
