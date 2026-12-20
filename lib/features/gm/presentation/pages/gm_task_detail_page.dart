import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../i18n/gm_strings.dart';
import '../../models/gm_models.dart';
import '../../state/gm_controller.dart';
import '../widgets/gm_motion.dart';
import '../widgets/gm_scaffold_bg.dart';
import 'gm_evidence_capture_page.dart';

class GmTaskDetailPage extends StatelessWidget {
  const GmTaskDetailPage({
    super.key,
    required this.taskId,
    required this.controller,
    required this.localeController,
    required this.onOpenAnnouncements,
    required this.onOpenMember,
  });

  final String taskId;
  final GmController controller;
  final LocaleController localeController;
  final VoidCallback onOpenAnnouncements;
  final ValueChanged<GmTeamMember> onOpenMember;

  Future<void> _completeWithPhoto(BuildContext context, GmTask task) async {
    final evidence = await Navigator.of(context).push<GmEvidence>(
      gmRoute<GmEvidence>(
        GmEvidenceCapturePage(
          locationLabel: '${task.campName} · ${task.areaName}',
          localeController: localeController,
          photoRequired: task.photoRequired,
        ),
      ),
    );
    if (evidence != null) {
      controller.submitTaskForTest(taskId: task.id, evidence: evidence);
      if (context.mounted) {
        final s = GmStrings.of(localeController.locale);
        showGmToast(context, s.taskSubmittedToast(task.verifierName));
      }
    }
  }

  void _verify(BuildContext context, GmTask task) {
    controller.verifyTask(task.id);
    showGmToast(context, GmStrings.of(localeController.locale).taskVerifiedToast);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([controller, localeController]),
      builder: (context, _) {
        final task = controller.taskById(taskId);
        if (task == null) {
          return const Scaffold(body: SizedBox.shrink());
        }
        final s = GmStrings.of(localeController.locale);
        final programColor = GmColors.programColor(task.program);
        final assigneeMember = controller.memberById(task.assigneeId);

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
                      leadingBackLabel: s.navTasks,
                    ),
                    const SizedBox(height: 16),

                    // Header badges
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _BadgePill(
                          label: s.programName(task.program).toUpperCase(),
                          color: programColor,
                        ),
                        if (task.isOverdue)
                          _BadgePill(
                            label: s.overdueTaskBadge,
                            color: GmColors.coral,
                          ),
                        _BadgePill(
                          label: s.taskStatusLabel(task.status),
                          color: _statusColor(task.status),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      s.isAr ? task.titleAr : task.title,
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
                        const Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: GmColors.emerald,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            '${s.regionName(task.region)} › ${task.campName} › ${task.areaName}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: GmColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Progress & SLA card
                    GmGlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.access_time_rounded,
                                size: 16,
                                color: task.isOverdue
                                    ? GmColors.coral
                                    : GmColors.sky,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                s.isAr ? task.slaLabelAr : task.slaLabel,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: task.isOverdue
                                      ? GmColors.coral
                                      : GmColors.textPrimary,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '${task.progressPercent}%',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: programColor,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: task.progressPercent / 100.0,
                              minHeight: 7,
                              backgroundColor: const Color(0xFF18263D),
                              valueColor: AlwaysStoppedAnimation(programColor),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            s.isAr ? task.descriptionAr : task.description,
                            style: const TextStyle(
                              fontSize: 13.5,
                              height: 1.5,
                              color: GmColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Governance metadata: Assigned by (GPM), Verifier, Assignee, Photo required
                    GmGlassCard(
                      child: Column(
                        children: [
                          _MetaRow(label: s.assignedBy, value: task.assignedByName),
                          const Divider(color: GmColors.divider, height: 18),
                          _MetaRow(label: s.verifier, value: task.verifierName),
                          const Divider(color: GmColors.divider, height: 18),
                          _MetaRow(label: s.assignee, value: task.assigneeName),
                          const Divider(color: GmColors.divider, height: 18),
                          _MetaRow(
                            label: s.photoProof,
                            value: task.photoRequired
                                ? s.requiredLabel
                                : s.optionalLabel,
                            valueColor: task.photoRequired
                                ? GmColors.amber
                                : GmColors.textSecondary,
                          ),
                        ],
                      ),
                    ),

                    // Checklist (checklist.submit permission)
                    if (task.checklist.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Text(
                        s.checklistTitle,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: GmColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      GmGlassCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        child: Column(
                          children: task.checklist.map((item) {
                            return CheckboxListTile(
                              value: item.checked,
                              activeColor: GmColors.emerald,
                              checkColor: const Color(0xFF04111F),
                              onChanged: controller.canEditChecklist(task)
                                  ? (_) => controller.toggleChecklistItem(
                                      task.id,
                                      item.id,
                                    )
                                  : null,
                              title: Text(
                                s.isAr ? item.titleAr : item.title,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: item.checked
                                      ? GmColors.textMuted
                                      : GmColors.textPrimary,
                                  decoration: item.checked
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],

                    // Submitted evidence list
                    if (task.evidences.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Text(
                        s.submittedEvidence,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: GmColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...task.evidences.map(
                        (ev) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GmGlassCard(
                            borderColor:
                                GmColors.emerald.withValues(alpha: 0.4),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: GmColors.emerald
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: ev.imageBytes != null
                                      ? ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          child: Image.memory(
                                            ev.imageBytes!,
                                            fit: BoxFit.cover,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.verified_rounded,
                                          color: GmColors.emerald,
                                        ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${ev.locationLabel} · ${ev.coordinates}',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: GmColors.textPrimary,
                                        ),
                                      ),
                                      if (ev.note != null) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          ev.note!,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: GmColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 22),

                    // Primary action, by what the backend allows this viewer:
                    // the assignee submits for test with photo evidence; a
                    // holder of task.verify verifies the team's RTT tasks.
                    if (controller.checklistBlocksSubmit(task))
                      GmGlassCard(
                        key: const Key('task_finish_checklist_hint'),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.checklist_rounded,
                              color: GmColors.amber,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                s.finishChecklistFirst,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: GmColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (controller.canSubmitForTest(task))
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: const Key('task_complete_photo_button'),
                          onPressed: () => _completeWithPhoto(context, task),
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: Text(
                            s.completeWithPhoto,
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
                      )
                    else if (controller.canVerify(task))
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: const Key('task_verify_button'),
                          onPressed: () => _verify(context, task),
                          icon: const Icon(Icons.verified_outlined),
                          label: Text(
                            s.verifyTask,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: GmColors.emerald,
                            foregroundColor: const Color(0xFF04111F),
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      )
                    else if (task.status == GmTaskStatus.readyToTest)
                      _StatusBanner(
                        icon: Icons.hourglass_top_rounded,
                        color: GmColors.purple,
                        text: s.awaitingVerification(task.verifierName),
                      )
                    else if (task.isClosed)
                      _StatusBanner(
                        icon: task.status == GmTaskStatus.done
                            ? Icons.check_circle_outline_rounded
                            : Icons.block_rounded,
                        color: task.status == GmTaskStatus.done
                            ? GmColors.emerald
                            : GmColors.textMuted,
                        text: task.status == GmTaskStatus.done
                            ? s.completedStatus
                            : s.cancelledStatus,
                      )
                    else
                      _StatusBanner(
                        icon: Icons.info_outline_rounded,
                        color: GmColors.textSecondary,
                        text: s.onlyAssigneeSubmits,
                      ),

                    if (assigneeMember != null) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton.icon(
                          onPressed: () => onOpenMember(assigneeMember),
                          icon: const Icon(Icons.person_outline_rounded, size: 19),
                          label: Text(
                            '${s.viewMember} (${assigneeMember.name})',
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: GmColors.textSecondary,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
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

class _BadgePill extends StatelessWidget {
  const _BadgePill({required this.label, required this.color});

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

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: GmColors.textMuted,
          ),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: valueColor ?? GmColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

Color _statusColor(GmTaskStatus status) {
  switch (status) {
    case GmTaskStatus.open:
      return GmColors.sky;
    case GmTaskStatus.inProgress:
      return GmColors.amber;
    case GmTaskStatus.readyToTest:
      return GmColors.purple;
    case GmTaskStatus.done:
      return GmColors.emerald;
    case GmTaskStatus.cancelled:
      return GmColors.textMuted;
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return GmGlassCard(
      borderColor: color.withValues(alpha: 0.5),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
