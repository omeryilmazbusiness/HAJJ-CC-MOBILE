import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../i18n/gm_strings.dart';
import '../../models/gm_models.dart';
import '../../state/gm_controller.dart';
import '../widgets/gm_scaffold_bg.dart';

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

  void _mockCall(BuildContext context, String name, String phone) {
    final s = GmStrings.of(
      localeController.locale,
      upline: controller.viewer.reportsToRole,
    );
    showGmToast(context, s.callingToast(name, phone));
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
            : issue.isEscalated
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
                    const SizedBox(height: 16),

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

                    if (issue.escalationReason != null) ...[
                      const SizedBox(height: 12),
                      GmGlassCard(
                        borderColor: GmColors.purple.withValues(alpha: 0.45),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.escalationReasonLabel,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: GmColors.purple,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              issue.escalationReason!,
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: GmColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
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
                                onPressed: () => _mockCall(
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
                                onPressed: () => _mockCall(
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

                    // Backend QMS flow: open → acknowledged → in_progress →
                    // resolved (qms.issue.manage).
                    if (!issue.isResolved && controller.canManageIssues) ...[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: Key(
                            issue.status == GmIssueStatus.open
                                ? 'issue_acknowledge_button'
                                : 'issue_mark_resolved_button',
                          ),
                          onPressed: () {
                            if (issue.status == GmIssueStatus.open) {
                              controller.acknowledgeIssue(issue.id);
                              showGmToast(context, s.issueAcknowledgedToast);
                            } else {
                              controller.resolveIssue(issueId: issue.id);
                              showGmToast(context, s.issueResolvedToast);
                            }
                          },
                          icon: Icon(
                            issue.status == GmIssueStatus.open
                                ? Icons.task_alt_rounded
                                : Icons.check_circle_outline_rounded,
                          ),
                          label: Text(
                            issue.status == GmIssueStatus.open
                                ? s.acknowledgeIssue
                                : s.markResolved,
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
                    // Send up to the direct superior: issue managers, or
                    // the reporter of the issue (an Amir to the Camp
                    // Manager).
                    if (controller.canEscalate(issue))
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          key: const Key('issue_send_to_gpm_button'),
                          onPressed: () => _openEscalateSheet(context, issue),
                          icon: const Icon(Icons.north_east_rounded, size: 18),
                          label: Text(
                            s.sendToGpm,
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
                  const Icon(Icons.north_east_rounded, color: GmColors.purple),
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
