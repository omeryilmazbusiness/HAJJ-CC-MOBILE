import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../i18n/gm_strings.dart';
import '../../models/gm_models.dart';
import '../../state/gm_controller.dart';
import '../widgets/gm_call.dart';
import '../widgets/gm_motion.dart';
import '../widgets/gm_scaffold_bg.dart';
import 'gm_send_fix_page.dart';

class GmIssueDetailPage extends StatelessWidget {
  const GmIssueDetailPage({
    super.key,
    required this.issueId,
    required this.controller,
    required this.localeController,
    required this.onOpenAnnouncements,
  });

  final String issueId;
  final GmController controller;
  final LocaleController localeController;
  final VoidCallback onOpenAnnouncements;

  void _call(BuildContext context, String name, String phone) {
    final s = GmStrings.of(
      localeController.locale,
      upline: controller.viewer.reportsToRole,
    );
    gmCall(context, s, name, phone);
  }

  Future<void> _sendFix(BuildContext context, GmIssue issue) async {
    final sent = await Navigator.of(context).push<bool>(
      gmRoute<bool>(
        GmSendFixPage(
          issueId: issue.id,
          controller: controller,
          localeController: localeController,
        ),
      ),
    );
    if (sent == true && context.mounted) {
      showGmToast(
        context,
        GmStrings.of(localeController.locale).issueInReviewToast,
      );
    }
  }

  Future<void> _openEscalateSheet(BuildContext context, GmIssue issue) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EscalateIssueSheet(
        issueId: issue.id,
        controller: controller,
        localeController: localeController,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([controller, localeController]),
      builder: (context, _) {
        final issue = controller.issueById(issueId);
        if (issue == null) return const Scaffold(body: SizedBox.shrink());
        final s = GmStrings.of(
          localeController.locale,
          upline: controller.viewer.reportsToRole,
        );
        final severityColor = issue.isResolved
            ? GmColors.emerald
            : issue.isInReview
            ? GmColors.sky
            : issue.isEscalated || issue.isBlockedBelow
            ? GmColors.purple
            : GmColors.severityColor(issue.severity);

        return Directionality(
          textDirection: localeController.textDirection,
          child: Scaffold(
            backgroundColor: GmColors.bgBottom,
            body: GmHudBackground(
              child: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  children: [
                    GmTopBar(
                      localeController: localeController,
                      unreadAnnouncements: controller.unreadAnnouncementsCount,
                      onOpenAnnouncements: onOpenAnnouncements,
                      leadingBackLabel: s.navIssues,
                    ),
                    const SizedBox(height: 16),

                    // Severity & status pills
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _IssueBadge(
                          label: s.severityLabel(issue.severity).toUpperCase(),
                          color: GmColors.severityColor(issue.severity),
                        ),
                        _IssueBadge(
                          label: s.issueStateLabel(issue),
                          color: severityColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      s.isAr ? issue.titleAr : issue.title,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                        color: GmColors.textPrimary,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        GmRegionFlag(
                          region: issue.region,
                          width: 22,
                          height: 15,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${s.regionName(issue.region)} › ${issue.campName} › ${issue.areaName}',
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: GmColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (issue.itemCode != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.qr_code_2_rounded,
                            size: 18,
                            color: GmColors.sky,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            issue.itemCode!,
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.4,
                              color: GmColors.sky,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),

                    if (issue.reply != null) ...[
                      _NoteStrip(
                        label: issue.reply!.isSolution
                            ? s.solutionLabel
                            : s.sentBackLabel,
                        text: s.isAr ? issue.reply!.textAr : issue.reply!.text,
                        color: issue.reply!.isSolution
                            ? GmColors.emerald
                            : GmColors.amber,
                      ),
                      const SizedBox(height: 16),
                    ],
                    // Description
                    GmGlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            issue.reportedAtLabel,
                            style: const TextStyle(
                              fontSize: 12,
                              color: GmColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            s.isAr ? issue.descriptionAr : issue.description,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.5,
                              color: GmColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (issue.blocks.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Text(
                        controller.canManageIssues
                            ? s.statusBlocked
                            : s.sentUpLabel,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: GmColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _BlockPath(
                        blocks: issue.blocks,
                        waitingFor: issue.escalatedTo,
                        strings: s,
                      ),
                    ],

                    const SizedBox(height: 16),

                    // Photos strip
                    Text(
                      s.photosLabel,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: GmColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 106,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: issue.photoLabels.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (_, idx) {
                          final bytes = idx < issue.evidences.length
                              ? issue.evidences[idx].imageBytes
                              : null;
                          return Container(
                            width: 164,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              image: bytes == null
                                  ? null
                                  : DecorationImage(
                                      image: MemoryImage(bytes),
                                      fit: BoxFit.cover,
                                      opacity: 0.55,
                                    ),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFF152740), Color(0xFF0A1424)],
                              ),
                              border: Border.all(color: GmColors.cardBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Icon(
                                  Icons.photo_camera_back_outlined,
                                  color: GmColors.sky,
                                  size: 24,
                                ),
                                Text(
                                  issue.photoLabels[idx],
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: GmColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 18),

                    if (issue.fixEvidences.isNotEmpty) ...[
                      Text(
                        s.fixedStateLabel,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: GmColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 118,
                        child: ListView(
                          key: const Key('issue_fix_evidence'),
                          scrollDirection: Axis.horizontal,
                          children: [
                            for (final e in issue.fixEvidences)
                              GmEvidenceTile(evidence: e),
                          ],
                        ),
                      ),
                      if (issue.resolutionNote != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          issue.resolutionNote!,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: GmColors.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                    ],

                    // Contractor & Reporter cards with direct Call actions
                    GmGlassCard(
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.contractorLabel,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: GmColors.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      issue.contractorName,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: GmColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      issue.contractorCompany,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: GmColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              FilledButton.icon(
                                onPressed: () => _call(
                                  context,
                                  issue.contractorName,
                                  issue.contractorPhone,
                                ),
                                icon: const Icon(
                                  Icons.phone_outlined,
                                  size: 17,
                                ),
                                label: Text(s.actionCall),
                                style: FilledButton.styleFrom(
                                  backgroundColor: GmColors.emerald.withValues(
                                    alpha: 0.18,
                                  ),
                                  foregroundColor: GmColors.emerald,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(color: GmColors.divider, height: 22),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.reporterLabel,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: GmColors.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      issue.reporterName,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: GmColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      issue.reporterRole,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: GmColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _call(
                                  context,
                                  issue.reporterName,
                                  issue.reporterPhone,
                                ),
                                icon: const Icon(
                                  Icons.phone_outlined,
                                  size: 17,
                                ),
                                label: Text(s.actionCall),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: GmColors.sky,
                                  side: BorderSide(
                                    color: GmColors.sky.withValues(alpha: 0.45),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    // open → acknowledged → sent for the GPM's approval with
                    // a photo of the fixed state (qms.issue.manage).
                    if (issue.isActionable && controller.canManageIssues) ...[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: Key(
                            issue.status == GmIssueStatus.open
                                ? 'issue_acknowledge_button'
                                : 'issue_send_fix_button',
                          ),
                          onPressed: () {
                            if (issue.status == GmIssueStatus.open) {
                              controller.acknowledgeIssue(issue.id);
                              showGmToast(context, s.issueAcknowledgedToast);
                            } else {
                              _sendFix(context, issue);
                            }
                          },
                          icon: Icon(
                            issue.status == GmIssueStatus.open
                                ? Icons.task_alt_rounded
                                : Icons.add_a_photo_outlined,
                          ),
                          label: Text(
                            issue.status == GmIssueStatus.open
                                ? s.acknowledgeIssue
                                : s.sendForApproval,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: GmColors.emerald,
                            foregroundColor: const Color(0xFF031912),
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    // Cannot be solved here: goes up to the direct superior.
                    // An Amir sends their own report to the Camp Manager.
                    if (controller.canEscalate(issue))
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          key: const Key('issue_send_to_gpm_button'),
                          onPressed: () => _openEscalateSheet(context, issue),
                          icon: Icon(
                            controller.canManageIssues
                                ? Icons.block_rounded
                                : Icons.north_east_rounded,
                            size: 18,
                          ),
                          label: Text(
                            controller.canManageIssues
                                ? s.markBlocked
                                : s.sendToGpm,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: GmColors.purple,
                            side: BorderSide(
                              color: GmColors.purple.withValues(alpha: 0.5),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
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

class _EscalateIssueSheet extends StatefulWidget {
  const _EscalateIssueSheet({
    required this.issueId,
    required this.controller,
    required this.localeController,
  });

  final String issueId;
  final GmController controller;
  final LocaleController localeController;

  @override
  State<_EscalateIssueSheet> createState() => _EscalateIssueSheetState();
}

class _EscalateIssueSheetState extends State<_EscalateIssueSheet> {
  final TextEditingController _reasonController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = GmStrings.of(
      widget.localeController.locale,
      upline: widget.controller.viewer.reportsToRole,
    );
    return Directionality(
      textDirection: widget.localeController.textDirection,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          decoration: const BoxDecoration(
            color: Color(0xFF0A1424),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(top: BorderSide(color: Color(0x40A78BFA), width: 1)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: GmColors.textDim,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.block_rounded, color: GmColors.purple),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.escalateReasonTitle,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: GmColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                key: const Key('issue_escalate_reason_field'),
                controller: _reasonController,
                maxLines: 3,
                style: const TextStyle(
                  color: GmColors.textPrimary,
                  fontSize: 14,
                ),
                decoration: InputDecoration(
                  hintText: s.escalateReasonHint,
                  hintStyle: const TextStyle(color: GmColors.textMuted),
                  errorText: _errorText,
                  filled: true,
                  fillColor: const Color(0xFF101C30),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: GmColors.cardBorder),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                key: const Key('issue_confirm_escalate_button'),
                onPressed: () {
                  final reason = _reasonController.text.trim();
                  if (reason.isEmpty) {
                    setState(() => _errorText = s.requiredLabel);
                    return;
                  }
                  widget.controller.escalateIssue(
                    issueId: widget.issueId,
                    reason: reason,
                  );
                  Navigator.of(context).pop();
                  showGmToast(context, s.issueEscalatedToast);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: GmColors.purple,
                  foregroundColor: const Color(0xFF0A0618),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  s.confirmEscalate,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IssueBadge extends StatelessWidget {
  const _IssueBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: color,
        ),
      ),
    );
  }
}

/// A short message with a coloured edge, such as the GPM's answer.
class _NoteStrip extends StatelessWidget {
  const _NoteStrip({
    required this.label,
    required this.text,
    required this.color,
  });

  final String label;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.fromSTEB(14, 4, 0, 4),
      decoration: BoxDecoration(
        border: BorderDirectional(start: BorderSide(color: color, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 14.5,
              height: 1.45,
              color: GmColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Who could not solve the issue and why, from the lowest role up, and who
/// has it now.
class _BlockPath extends StatelessWidget {
  const _BlockPath({
    required this.blocks,
    required this.waitingFor,
    required this.strings,
  });

  final List<GmIssueBlock> blocks;
  final String? waitingFor;
  final GmStrings strings;

  @override
  Widget build(BuildContext context) {
    final target = waitingFor;
    return Column(
      key: const Key('issue_block_path'),
      children: [
        for (final (i, b) in blocks.indexed)
          _step(
            title: strings.roleLabel(b.role),
            time: b.timeLabel,
            text: strings.isAr ? b.reasonAr : b.reason,
            filled: true,
            last: target == null && i == blocks.length - 1,
          ),
        if (target != null)
          _step(title: strings.roleLabel(target), filled: false, last: true),
      ],
    );
  }

  Widget _step({
    required String title,
    required bool filled,
    required bool last,
    String? time,
    String? text,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 14,
            child: Column(
              children: [
                const SizedBox(height: 4),
                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled ? GmColors.purple : null,
                    border: Border.all(color: GmColors.purple, width: 2),
                  ),
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      color: GmColors.purple.withValues(alpha: 0.35),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: filled
                                ? GmColors.textPrimary
                                : GmColors.purple,
                          ),
                        ),
                      ),
                      if (time != null)
                        Text(
                          time,
                          style: const TextStyle(
                            fontSize: 12,
                            color: GmColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                  if (text != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      text,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        color: GmColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
