import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../i18n/gm_strings.dart';
import '../../models/gm_models.dart';
import '../../state/gm_controller.dart';
import '../widgets/gm_scaffold_bg.dart';

/// Team Member profile page matching Page 5 of the design PDF.
/// Actions: Call, Message (quick mock sheet), Assign (reassign an existing GM task).
class GmTeamMemberPage extends StatelessWidget {
  const GmTeamMemberPage({
    super.key,
    required this.memberId,
    required this.controller,
    required this.localeController,
    required this.onOpenAnnouncements,
    required this.onOpenTask,
  });

  final String memberId;
  final GmController controller;
  final LocaleController localeController;
  final VoidCallback onOpenAnnouncements;
  final ValueChanged<GmTask> onOpenTask;

  void _mockCall(BuildContext context, GmTeamMember member) {
    final s = GmStrings.of(localeController.locale);
    showGmToast(context, s.callingToast(member.name, member.phone));
  }

  Future<void> _openMessageSheet(
    BuildContext context,
    GmTeamMember member,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _QuickMessageSheet(
        memberName: member.name,
        localeController: localeController,
        onSent: () {
          final s = GmStrings.of(localeController.locale);
          showGmToast(context, s.messageSentToast(member.name));
        },
      ),
    );
  }

  /// Reassign an existing task from GM's scope to this team member.
  /// Per GM rules: GM cannot create tasks from scratch, only assign/reassign existing tasks.
  Future<void> _openAssignExistingTaskSheet(
    BuildContext context,
    GmTeamMember member,
  ) async {
    final s = GmStrings.of(localeController.locale);
    final candidates = controller.tasks
        .where(
          (t) =>
              t.assigneeId != member.id &&
              t.status != GmTaskStatus.completed,
        )
        .toList();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Directionality(
          textDirection: localeController.textDirection,
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.72,
            ),
            decoration: const BoxDecoration(
              color: Color(0xFF0A1424),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(
                top: BorderSide(color: Color(0x40F59E0B), width: 1),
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
                          '${s.assignExistingTaskTitle} → ${member.name}',
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: GmColors.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: GmColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(color: GmColors.divider, height: 1),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(16),
                    itemCount: candidates.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final t = candidates[idx];
                      return GmGlassCard(
                        onTap: () {
                          controller.reassignTaskToMember(
                            taskId: t.id,
                            memberId: member.id,
                          );
                          Navigator.of(ctx).pop();
                          showGmToast(context, s.taskReassignedToast(member.name));
                        },
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Icon(
                              GmColors.programIcon(t.program),
                              color: GmColors.programColor(t.program),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.isAr ? t.titleAr : t.title,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                      color: GmColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${t.campName} · ${t.assigneeName}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: GmColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.person_add_alt_1_outlined,
                              color: GmColors.amber,
                              size: 20,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([controller, localeController]),
      builder: (context, _) {
        final member = controller.memberById(memberId);
        if (member == null) return const Scaffold(body: SizedBox.shrink());
        final s = GmStrings.of(localeController.locale);
        final memberTasks = controller.tasksForMember(member.id);
        final stars = member.starCount > 0 ? '${'★' * member.starCount} ' : '';

        return Directionality(
          textDirection: localeController.textDirection,
          child: Scaffold(
            backgroundColor: GmColors.bgBottom,
            body: GmHudBackground(
              child: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                  children: [
                    GmTopBar(
                      localeController: localeController,
                      unreadAnnouncements: controller.unreadAnnouncementsCount,
                      onOpenAnnouncements: onOpenAnnouncements,
                      leadingBackLabel: s.navTeam,
                    ),
                    const SizedBox(height: 16),

                    // Large centered avatar with glow ring
                    Center(
                      child: GmAvatar(
                        initials: member.initials,
                        accent: member.avatarAccent,
                        size: 132,
                        showOnlineDot: true,
                        online: member.online,
                        showGlowRing: true,
                        photo: gmPhotoFor(member.name),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Name + Role + Reports to
                    Center(
                      child: Text(
                        member.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w700,
                          color: GmColors.textPrimary,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Center(
                      child: Text(
                        '$stars${s.roleSingle(member.role)} · ${member.assignmentLabel}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: GmColors.sky,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Center(
                      child: Text(
                        s.reportsToLine(member.reportsToLabel),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: GmColors.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),

                    // 3 Quick Actions: Call | Message | Assign
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _ActionIconButton(
                          icon: Icons.phone_outlined,
                          label: s.actionCall,
                          color: GmColors.emerald,
                          onTap: () => _mockCall(context, member),
                        ),
                        _ActionIconButton(
                          icon: Icons.chat_bubble_outline_rounded,
                          label: s.actionMessage,
                          color: GmColors.sky,
                          onTap: () => _openMessageSheet(context, member),
                        ),
                        _ActionIconButton(
                          icon: Icons.person_add_alt_1_outlined,
                          label: s.actionAssign,
                          color: GmColors.amber,
                          onTap: () =>
                              _openAssignExistingTaskSheet(context, member),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Divider(color: GmColors.divider, height: 1),
                    const SizedBox(height: 18),

                    // 3 Stat columns: Open tasks | Overdue | Issues
                    Row(
                      children: [
                        _StatColumn(
                          value: '${member.openTasks}',
                          label: s.openTasksLabel,
                          color: GmColors.sky,
                        ),
                        Container(
                          width: 1,
                          height: 44,
                          color: GmColors.divider,
                        ),
                        _StatColumn(
                          value: '${member.overdueTasks}',
                          label: s.overdueLabel,
                          color: GmColors.coral,
                        ),
                        Container(
                          width: 1,
                          height: 44,
                          color: GmColors.divider,
                        ),
                        _StatColumn(
                          value: '${member.issuesCount}',
                          label: s.issuesLabel,
                          color: GmColors.amber,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Track progress
                    Text(
                      s.trackProgress,
                      style: const TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w700,
                        color: GmColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _ProgramProgressRow(
                      icon: Icons.check_rounded,
                      label: s.programName(GmProgram.cahiziye),
                      percent: member.cahiziyeProgress,
                      color: GmColors.emerald,
                    ),
                    const SizedBox(height: 14),
                    _ProgramProgressRow(
                      icon: Icons.description_outlined,
                      label: s.programName(GmProgram.imtithal),
                      percent: member.imtithalProgress,
                      color: GmColors.sky,
                    ),
                    const SizedBox(height: 14),
                    _ProgramProgressRow(
                      icon: Icons.balance_rounded,
                      label: s.programName(GmProgram.qAndQ),
                      percent: member.qAndQProgress,
                      color: GmColors.amber,
                    ),
                    const SizedBox(height: 26),

                    // Active tasks header
                    Row(
                      children: [
                        Text(
                          s.activeTasks,
                          style: const TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w700,
                            color: GmColors.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${s.filterAll} ›',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: GmColors.sky,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (memberTasks.isEmpty)
                      GmGlassCard(
                        child: Text(
                          s.noTasksMatch,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: GmColors.textMuted,
                          ),
                        ),
                      )
                    else
                      ...memberTasks.map((task) {
                        final pColor = GmColors.programColor(task.program);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GmGlassCard(
                            onTap: () => onOpenTask(task),
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    Text(
                                      s.programName(task.program).toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: pColor,
                                      ),
                                    ),
                                    if (task.isOverdue)
                                      Text(
                                        s.overdueTaskBadge,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: GmColors.coral,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  s.isAr ? task.titleAr : task.title,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    color: GmColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${s.isAr ? task.slaLabelAr : task.slaLabel} · ${task.progressPercent}%',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: task.isOverdue
                                        ? GmColors.coral
                                        : GmColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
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

class _QuickMessageSheet extends StatefulWidget {
  const _QuickMessageSheet({
    required this.memberName,
    required this.localeController,
    required this.onSent,
  });

  final String memberName;
  final LocaleController localeController;
  final VoidCallback onSent;

  @override
  State<_QuickMessageSheet> createState() => _QuickMessageSheetState();
}

class _QuickMessageSheetState extends State<_QuickMessageSheet> {
  final TextEditingController _msgController = TextEditingController();

  @override
  void dispose() {
    _msgController.dispose();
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
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          decoration: const BoxDecoration(
            color: Color(0xFF0A1424),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: Color(0x3838BDF8), width: 1),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${s.sendMessageTitle} · ${widget.memberName}',
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: GmColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _msgController,
                maxLines: 3,
                style: const TextStyle(color: GmColors.textPrimary),
                decoration: InputDecoration(
                  hintText: s.messageHint,
                  hintStyle: const TextStyle(color: GmColors.textMuted),
                  filled: true,
                  fillColor: const Color(0xFF101C30),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: GmColors.cardBorder),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  widget.onSent();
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
                  s.send,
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

class _ActionIconButton extends StatelessWidget {
  const _ActionIconButton({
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 25),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              color: GmColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgramProgressRow extends StatelessWidget {
  const _ProgramProgressRow({
    required this.icon,
    required this.label,
    required this.percent,
    required this.color,
  });

  final IconData icon;
  final String label;
  final int percent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 12),
        SizedBox(
          width: 78,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: GmColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percent / 100.0,
              minHeight: 5,
              backgroundColor: const Color(0xFF1A2538),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
        const SizedBox(width: 14),
        SizedBox(
          width: 42,
          child: Text(
            '$percent%',
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
