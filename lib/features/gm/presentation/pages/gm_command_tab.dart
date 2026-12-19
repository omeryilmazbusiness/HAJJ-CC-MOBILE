import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../data/gm_mock_data.dart';
import '../../i18n/gm_strings.dart';
import '../../models/gm_models.dart';
import '../../state/gm_controller.dart';
import '../widgets/gm_charts.dart';
import '../widgets/gm_motion.dart';
import '../widgets/gm_scaffold_bg.dart';

class GmCommandTab extends StatelessWidget {
  const GmCommandTab({
    super.key,
    required this.controller,
    required this.localeController,
    required this.onOpenAnnouncements,
    required this.onSelectRegion,
    required this.onOpenTask,
    required this.onOpenIssue,
  });

  final GmController controller;
  final LocaleController localeController;
  final VoidCallback onOpenAnnouncements;
  final ValueChanged<GmRegion> onSelectRegion;
  final ValueChanged<GmTask> onOpenTask;
  final ValueChanged<GmIssue> onOpenIssue;

  @override
  Widget build(BuildContext context) {
    final s = GmStrings.of(localeController.locale);
    final stats = controller.currentProgramStats;
    final overdueTasks = controller.tasks.where((t) => t.isOverdue).toList();
    final GmTask? overdueTask =
        overdueTasks.isEmpty ? null : overdueTasks.first;
    final criticalIssues = controller.issues
        .where((i) => i.severity == GmIssueSeverity.critical && !i.isResolved)
        .toList();
    final GmIssue? criticalIssue =
        criticalIssues.isEmpty ? null : criticalIssues.first;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
      children: gmStagger([
        GmTopBar(
          localeController: localeController,
          unreadAnnouncements: controller.unreadAnnouncementsCount,
          onOpenAnnouncements: onOpenAnnouncements,
        ),
        const SizedBox(height: 14),
        // Profile Header Row
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    GmMockData.gmName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                      color: GmColors.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Text(
                        '★★★',
                        style: TextStyle(
                          fontSize: 12,
                          color: GmColors.amber,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          s.gmRoleShort,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: GmColors.amber,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GmHeaderActions(
              localeController: localeController,
              unreadAnnouncements: controller.unreadAnnouncementsCount,
              onOpenAnnouncements: onOpenAnnouncements,
            ),
          ],
        ),
        const SizedBox(height: 24),
        // Completion Ring + Multi-program Trend Chart
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            GmCompletionRing(
              percent: GmMockData.overallCompletion,
              completedLabel: s.completedLabel,
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: controller.cycleChartRange,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Text(
                            s.chartRangeLabel(controller.selectedChartRange),
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: GmColors.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Spacer(),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: GmColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  GmProgramSplineChart(
                    imtithalPercent: stats[GmProgram.imtithal] ?? 91,
                    cahiziyePercent: stats[GmProgram.cahiziye] ?? 82,
                    qAndQPercent: stats[GmProgram.qAndQ] ?? 76,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text(
                        s.programName(GmProgram.cahiziye),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: GmColors.emerald,
                        ),
                      ),
                      Text(
                        s.programName(GmProgram.imtithal),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: GmColors.sky,
                        ),
                      ),
                      Text(
                        s.programName(GmProgram.qAndQ),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: GmColors.amber,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        // Camp Completion Header
        Row(
          children: [
            Expanded(
              child: Text(
                s.campCompletion,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: GmColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              s.campsCount(14),
              style: const TextStyle(
                fontSize: 13.5,
                color: GmColors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Region completion list
        ...List.generate(GmMockData.regionCompletions.length, (i) {
          final item = GmMockData.regionCompletions[i];
          final percentColor = item.completionPercent >= 85
              ? GmColors.emerald
              : GmColors.amber;
          return Column(
            children: [
              InkWell(
                onTap: () => onSelectRegion(item.region),
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    children: [
                      GmRegionFlag(region: item.region, width: 44, height: 30),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.regionName(item.region),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: GmColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              s.campsCount(item.campCount),
                              style: const TextStyle(
                                fontSize: 13,
                                color: GmColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${item.completionPercent}%',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: percentColor,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: GmColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
              if (i < GmMockData.regionCompletions.length - 1)
                const Divider(color: GmColors.divider, height: 1),
            ],
          );
        }),
        const SizedBox(height: 24),
        // Needs Attention Header
        Text(
          s.needsAttention,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: GmColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        if (overdueTask == null && criticalIssue == null)
          GmGlassCard(
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_outline_rounded,
                  color: GmColors.emerald,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    s.allClearAttention,
                    style: const TextStyle(
                      fontSize: 14,
                      color: GmColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          )
        else ...[
          if (overdueTask != null)
            InkWell(
              onTap: () => onOpenTask(overdueTask),
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  children: [
                    const Icon(
                      Icons.access_time_rounded,
                      color: GmColors.coral,
                      size: 28,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.overdueTaskBadge,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.9,
                              color: GmColors.coral,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.isAr ? overdueTask.titleAr : overdueTask.title,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: GmColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: GmColors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          if (overdueTask != null && criticalIssue != null)
            const Divider(color: GmColors.divider, height: 1),
          if (criticalIssue != null)
            InkWell(
              onTap: () => onOpenIssue(criticalIssue),
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: GmColors.amber,
                      size: 28,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.criticalIssueBadge,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.9,
                              color: GmColors.amber,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.isAr
                                ? criticalIssue.titleAr
                                : criticalIssue.title,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: GmColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: GmColors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ]),
    );
  }
}
