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
      controller.completeTaskWithEvidence(
        taskId: task.id,
        evidence: evidence,
      );
      if (context.mounted) {
        final s = GmStrings.of(localeController.locale);
        showGmToast(
          context,
          task.requiresApproval
              ? s.taskSubmittedApprovalToast
              : s.taskCompletedToast,
        );
      }
    }
  }

  Future<void> _openSplitAssignSheet(BuildContext context, GmTask task) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SplitAssignSheet(
        taskId: task.id,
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
                        if (task.status == GmTaskStatus.pendingApproval)
                          _BadgePill(
                            label: s.pendingApprovalStatus,
                            color: GmColors.purple,
                          ),
                        if (task.status == GmTaskStatus.completed)
                          _BadgePill(
                            label: s.completedStatus,
                            color: GmColors.emerald,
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

                    // Governance metadata: Assigned by, Approver, Assignee, Photo required
                    GmGlassCard(
                      child: Column(
                        children: [
                          _MetaRow(label: s.assignedBy, value: task.assignedByName),
                          const Divider(color: GmColors.divider, height: 18),
                          _MetaRow(label: s.approver, value: task.approverName),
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
                              onChanged: (_) => controller.toggleChecklistItem(
                                task.id,
                                item.id,
                              ),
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

                    // Split assignments history
                    if (task.splitAssignments.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Text(
                        s.splitHistory,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: GmColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...task.splitAssignments.map(
                        (sp) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GmGlassCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: sp.memberIds.map((id) {
                                    final m = controller.memberById(id);
                                    return _BadgePill(
                                      label: m?.name ?? id,
                                      color: GmColors.sky,
                                    );
                                  }).toList(),
                                ),
                                if (sp.note.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    sp.note,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: GmColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 22),

                    // Primary Action: Complete with Photo Evidence (or pending status banner)
                    if (task.status == GmTaskStatus.pendingApproval)
                      GmGlassCard(
                        borderColor: GmColors.purple.withValues(alpha: 0.5),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.hourglass_top_rounded,
                              color: GmColors.purple,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                s.pendingApprovalStatus,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: GmColors.purple,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (task.status != GmTaskStatus.completed)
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
                      ),

                    const SizedBox(height: 10),

                    // Secondary Action: Split & Assign within GM subtree
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        key: const Key('task_split_assign_button'),
                        onPressed: () => _openSplitAssignSheet(context, task),
                        icon: const Icon(Icons.call_split_rounded, size: 19),
                        label: Text(
                          s.splitAndAssign,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: GmColors.amber,
                          side: BorderSide(
                            color: GmColors.amber.withValues(alpha: 0.45),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),

                    if (assigneeMember != null) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton.icon(
                          onPressed: () => onOpenMember(assigneeMember),
                          icon: const Icon(Icons.person_outline_rounded, size: 19),
                          label: Text(
                            '${s.reassignViaTeam} (${assigneeMember.name})',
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

class _SplitAssignSheet extends StatefulWidget {
  const _SplitAssignSheet({
    required this.taskId,
    required this.controller,
    required this.localeController,
  });

  final String taskId;
  final GmController controller;
  final LocaleController localeController;

  @override
  State<_SplitAssignSheet> createState() => _SplitAssignSheetState();
}

class _SplitAssignSheetState extends State<_SplitAssignSheet> {
  final Set<String> _selectedIds = <String>{};
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = GmStrings.of(widget.localeController.locale);
    return Directionality(
      textDirection: widget.localeController.textDirection,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.82,
          ),
          decoration: const BoxDecoration(
            color: Color(0xFF0A1424),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: Color(0x3838BDF8), width: 1),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: GmColors.textDim,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.splitModalTitle,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: GmColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: GmColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: GmColors.amber.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: GmColors.amber.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        color: GmColors.amber,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          s.splitResponsibilityNote,
                          style: const TextStyle(
                            fontSize: 12,
                            color: GmColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: widget.controller.team.length,
                  itemBuilder: (_, idx) {
                    final m = widget.controller.team[idx];
                    final checked = _selectedIds.contains(m.id);
                    return Material(
                      type: MaterialType.transparency,
                      child: CheckboxListTile(
                        value: checked,
                        activeColor: GmColors.sky,
                        checkColor: const Color(0xFF04111F),
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 6),
                        onChanged: (v) {
                          setState(() {
                            if (v == true) {
                              _selectedIds.add(m.id);
                            } else {
                              _selectedIds.remove(m.id);
                            }
                          });
                        },
                        title: Text(
                          m.name,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: GmColors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          '${s.roleSingle(m.role)} · ${m.assignmentLabel}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: GmColors.textMuted,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  children: [
                    TextField(
                      controller: _noteController,
                      maxLines: 2,
                      style: const TextStyle(
                        color: GmColors.textPrimary,
                        fontSize: 13.5,
                      ),
                      decoration: InputDecoration(
                        hintText: s.splitNoteHint,
                        hintStyle: const TextStyle(color: GmColors.textMuted),
                        filled: true,
                        fillColor: const Color(0xFF101C30),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              const BorderSide(color: GmColors.cardBorder),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _selectedIds.isEmpty
                            ? null
                            : () {
                                widget.controller.splitAndAssignTask(
                                  taskId: widget.taskId,
                                  memberIds: _selectedIds.toList(),
                                  note: _noteController.text,
                                );
                                final count = _selectedIds.length;
                                Navigator.of(context).pop();
                                showGmToast(context, s.taskSplitToast(count));
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: GmColors.sky,
                          foregroundColor: const Color(0xFF04111F),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          '${s.confirmSplit} (${_selectedIds.length})',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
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
