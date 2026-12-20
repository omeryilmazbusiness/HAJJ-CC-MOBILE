import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../i18n/gm_strings.dart';
import '../../models/gm_models.dart';
import '../../state/gm_controller.dart';
import '../widgets/gm_charts.dart';
import '../widgets/gm_motion.dart';
import '../widgets/gm_scaffold_bg.dart';

Color _pctColor(int p) => p >= 85
    ? GmColors.emerald
    : (p >= 70 ? GmColors.amber : GmColors.coral);

class GmCommandTab extends StatefulWidget {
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
  State<GmCommandTab> createState() => _GmCommandTabState();
}

class _GmCommandTabState extends State<GmCommandTab> {
  bool _ringOpen = false;
  final Set<GmRegion> _openRegions = {};
  String _openAttention = '';

  @override
  void initState() {
    super.initState();
    // A Region Supervisor has a single region: show its camps right away.
    final single = widget.controller.viewer.singleRegion;
    if (single != null) _openRegions.add(single);
  }

  List<(int, int)> _campsOf(GmRegion r) =>
      widget.controller.scenario.campCompletions[r] ?? const [];

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final s = GmStrings.of(widget.localeController.locale);
    final stats = controller.currentProgramStats;
    final overdueTasks = controller.tasks.where((t) => t.isOverdue).toList();
    final GmTask? overdueTask =
        overdueTasks.isEmpty ? null : overdueTasks.first;
    final criticalIssues = controller.issues
        .where((i) => i.severity == GmIssueSeverity.critical && !i.isResolved)
        .toList();
    final GmIssue? criticalIssue =
        criticalIssues.isEmpty ? null : criticalIssues.first;
    final unread = controller.announcements.where((a) => !a.read).toList();
    final GmAnnouncement? newest = unread.isEmpty ? null : unread.first;

    final imt = stats[GmProgram.imtithal] ?? 91;
    final cah = stats[GmProgram.cahiziye] ?? 82;
    final qq = stats[GmProgram.qAndQ] ?? 76;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 128),
      children: gmStagger([
        const GmBrandRow(),
        const SizedBox(height: 10),
        _header(s),
        _ringBlock(s, imt, cah, qq),
        AnimatedSize(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _ringOpen
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
                  child: Column(
                    children: [
                      _programRow(Icons.check_rounded, s.programName(GmProgram.cahiziye),
                          cah, GmColors.emerald),
                      _programRow(Icons.description_outlined,
                          s.programName(GmProgram.imtithal), imt, GmColors.sky),
                      _programRow(Icons.balance_rounded,
                          s.programName(GmProgram.qAndQ), qq, GmColors.amber),
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          switchInCurve: Curves.easeOutCubic,
          transitionBuilder: (child, anim) => SizeTransition(
            sizeFactor: anim,
            alignment: Alignment.topCenter,
            child: FadeTransition(opacity: anim, child: child),
          ),
          child: newest == null
              ? const SizedBox(key: ValueKey('none'), width: double.infinity)
              : _announcement(s, newest),
        ),
        const SizedBox(height: 22),
        if (controller.viewer.singleCamp != null)
          ..._blockSection(s)
        else ...[
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                s.campCompletion,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                  color: Color(0xFFF8FAFC),
                ),
              ),
            ),
            Text(
              s.campsCount(controller.scenario.totalCamps),
              style: const TextStyle(fontSize: 12, color: Color(0xFFA3B1C6)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final item in controller.scenario.regionCompletions)
          _regionRow(s, item),
        ],
        const SizedBox(height: 22),
        Text(
          s.needsAttention,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            color: Color(0xFFF8FAFC),
          ),
        ),
        const SizedBox(height: 6),
        if (overdueTask == null && criticalIssue == null)
          GmGlassCard(
            child: Row(
              children: [
                const Icon(Icons.check_circle_outline_rounded,
                    color: GmColors.emerald, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    s.allClearAttention,
                    style: const TextStyle(
                        fontSize: 14, color: GmColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        if (overdueTask != null)
          _attention(
            id: 't',
            color: GmColors.coral,
            icon: Icons.access_time_rounded,
            tag: s.overdueTaskBadge,
            title: s.isAr ? overdueTask.titleAr : overdueTask.title,
            meta: '${overdueTask.campName} · ${overdueTask.areaName}',
            cta: s.isAr ? 'فتح المهمة' : 'Open task',
            onOpen: () => widget.onOpenTask(overdueTask),
          ),
        if (criticalIssue != null)
          _attention(
            id: 'i',
            color: GmColors.amber,
            icon: Icons.warning_amber_rounded,
            tag: s.criticalIssueBadge,
            title: s.isAr ? criticalIssue.titleAr : criticalIssue.title,
            meta: '${criticalIssue.campName} · ${criticalIssue.areaName}',
            cta: s.isAr ? 'فتح البلاغ' : 'Open issue',
            onOpen: () => widget.onOpenIssue(criticalIssue),
          ),
      ]),
    );
  }

  /// Camp Manager: completion per block of the single camp.
  List<Widget> _blockSection(GmStrings s) {
    final blocks = widget.controller.scenario.blockCompletions;
    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(
              s.blockCompletion,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
                color: Color(0xFFF8FAFC),
              ),
            ),
          ),
          Text(
            s.blocksCount(blocks.length),
            style: const TextStyle(fontSize: 12, color: Color(0xFFA3B1C6)),
          ),
        ],
      ),
      const SizedBox(height: 6),
      for (final b in blocks)
        Container(
          key: Key('command_block_${b.$1}'),
          height: 48,
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Color(0x12FFFFFF))),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              SizedBox(
                width: 96,
                child: Text(
                  s.blockLabel(b.$1),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFE2E8F0),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GmBar(
                  percent: b.$2,
                  color: _pctColor(b.$2),
                  height: 5,
                  glow: true,
                ),
              ),
              SizedBox(
                width: 54,
                child: Text(
                  '${b.$2}%',
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _pctColor(b.$2),
                  ),
                ),
              ),
            ],
          ),
        ),
    ];
  }

  Widget _header(GmStrings s) {
    final viewer = widget.controller.viewer;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
      child: Row(
        children: [
          GmAvatar(
            initials: viewer.initials,
            accent: GmColors.sky,
            size: 46,
            showGlowRing: true,
            photo: viewer.photo,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.isAr ? viewer.nameAr : viewer.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 19,
                    height: 26 / 19,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                    color: Color(0xFFF8FAFC),
                  ),
                ),
                Row(
                  children: [
                    Text(
                      viewer.starsLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        color: GmColors.amber,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        s.isAr ? viewer.roleShortAr : viewer.roleShort,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFFBBF24),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          GmHeaderActions(
            localeController: widget.localeController,
            unreadAnnouncements: widget.controller.unreadAnnouncementsCount,
            onOpenAnnouncements: widget.onOpenAnnouncements,
          ),
        ],
      ),
    );
  }

  Widget _ringBlock(GmStrings s, int imt, int cah, int qq) {
    return GmPressScale(
      child: GestureDetector(
        key: const Key('gm_ring_toggle'),
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _ringOpen = !_ringOpen),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 8, 2, 6),
          child: Row(
            children: [
              SizedBox(
                width: 104,
                height: 104,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const GmSpinningArc(size: 104),
                    GmCompletionRing(
                      percent: widget.controller.scenario.overallCompletion,
                      completedLabel: s.completedLabel,
                      size: 90,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          s.chartRangeLabel(widget.controller.selectedChartRange),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFA3B1C6),
                          ),
                        ),
                        const Spacer(),
                        AnimatedRotation(
                          turns: _ringOpen ? (s.isAr ? -0.25 : 0.25) : 0,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                          child: const Icon(Icons.chevron_right_rounded,
                              size: 16, color: Color(0xFFA3B1C6)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    GmProgramSplineChart(
                      imtithalPercent: imt,
                      cahiziyePercent: cah,
                      qAndQPercent: qq,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      children: [
                        Text(s.programName(GmProgram.cahiziye),
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: GmColors.emerald)),
                        Text(s.programName(GmProgram.imtithal),
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: GmColors.sky)),
                        Text(s.programName(GmProgram.qAndQ),
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: GmColors.amber)),
                      ],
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

  Widget _programRow(IconData icon, String label, int pct, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 9),
      child: Row(
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(width: 12),
          SizedBox(
            width: 84,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFF1F5F9)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: GmBar(percent: pct, color: color, height: 4)),
          SizedBox(
            width: 54,
            child: Text(
              '$pct%',
              textAlign: TextAlign.end,
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _announcement(GmStrings s, GmAnnouncement a) {
    return Container(
      key: ValueKey(a.id),
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.fromLTRB(2, 12, 2, 12),
      decoration: const BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: Color(0x14FFFFFF)),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.campaign_outlined, size: 30, color: GmColors.purple),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.isAr ? 'إعلان جديد' : 'NEW ANNOUNCEMENT',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: GmColors.purple,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  s.isAr ? a.titleAr : a.title,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 20 / 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFF1F5F9),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${a.senderName} · ${s.isAr ? a.timeAgoAr : a.timeAgo}',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF7F8DA3)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          GmPressScale(
            child: GestureDetector(
              key: const Key('gm_announcement_ack'),
              behavior: HitTestBehavior.opaque,
              onTap: () => widget.controller.markAnnouncementRead(a.id),
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0x2438BDF8),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  s.isAr ? 'قرأت وفهمت' : 'Got it',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF7DD3FC),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _regionRow(GmStrings s, GmRegionCompletion item) {
    final open = _openRegions.contains(item.region);
    final color = _pctColor(item.completionPercent) == GmColors.coral
        ? GmColors.amber
        : _pctColor(item.completionPercent);
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0x12FFFFFF))),
      ),
      child: Column(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() {
              if (open) {
                _openRegions.remove(item.region);
              } else {
                _openRegions.add(item.region);
              }
            }),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Row(
                  children: [
                    GmRegionFlag(region: item.region, width: 44, height: 30),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            s.regionName(item.region),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFF8FAFC),
                            ),
                          ),
                          Text(
                            s.campsCount(item.campCount),
                            style: const TextStyle(
                                fontSize: 12, color: Color(0xFFA3B1C6)),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${item.completionPercent}%',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                        color: color,
                      ),
                    ),
                    const SizedBox(width: 6),
                    AnimatedRotation(
                      turns: open ? (s.isAr ? -0.25 : 0.25) : 0,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      child: const Icon(Icons.chevron_right_rounded,
                          size: 18, color: Color(0xFFA3B1C6)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: open
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      children: [
                        for (final c in _campsOf(item.region))
                          Padding(
                            padding: const EdgeInsetsDirectional.only(start: 58),
                            child: SizedBox(
                              height: 44,
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 78,
                                    child: Text(
                                      s.isAr ? 'المخيم ${c.$1}' : 'Camp ${c.$1}',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFE2E8F0),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: GmBar(
                                      percent: c.$2,
                                      color: _pctColor(c.$2),
                                      height: 5,
                                      glow: true,
                                    ),
                                  ),
                                  SizedBox(
                                    width: 54,
                                    child: Text(
                                      '${c.$2}%',
                                      textAlign: TextAlign.end,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: _pctColor(c.$2),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        // A Region Supervisor's only region needs no jump.
                        if (!widget.controller.viewer.isSupervisor)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(start: 58),
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton(
                              onPressed: () =>
                                  widget.onSelectRegion(item.region),
                              child: Text(
                                s.isAr ? 'عرض المنطقة' : 'View region',
                                style: const TextStyle(
                                    color: GmColors.sky,
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  Widget _attention({
    required String id,
    required Color color,
    required IconData icon,
    required String tag,
    required String title,
    required String meta,
    required String cta,
    required VoidCallback onOpen,
  }) {
    final open = _openAttention == id;
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0x12FFFFFF))),
      ),
      child: Column(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _openAttention = open ? '' : id),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 84),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 16),
                child: Row(
                  children: [
                    Icon(icon, size: 34, color: color),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tag,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: color,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 17,
                              height: 23 / 17,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFF8FAFC),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 28,
                      child: AnimatedRotation(
                        turns: open ? 0.25 : 0,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        child: const Icon(Icons.chevron_right_rounded,
                            size: 20, color: Color(0xFFA3B1C6)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: open
                ? Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(50, 0, 2, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          meta,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 21 / 14,
                            color: Color(0xFFCBD5E1),
                          ),
                        ),
                        const SizedBox(height: 10),
                        GmPressScale(
                          child: GestureDetector(
                            onTap: onOpen,
                            child: Container(
                              height: 44,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: GmColors.sky,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                cta,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF080C14),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

/// Slowly rotating dashed arc around the completion ring.
class GmSpinningArc extends StatefulWidget {
  const GmSpinningArc({super.key, required this.size});

  final double size;

  @override
  State<GmSpinningArc> createState() => _GmSpinningArcState();
}

class _GmSpinningArcState extends State<GmSpinningArc>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => CustomPaint(
        size: Size.square(widget.size),
        painter: _ArcPainter(_c.value * 2 * math.pi),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  _ArcPainter(this.angle);

  final double angle;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2 - 1;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x8C38BDF8);
    canvas.drawArc(
      Rect.fromCircle(center: size.center(Offset.zero), radius: r),
      angle,
      2 * math.pi * 0.2,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ArcPainter old) => old.angle != angle;
}

/// Animated thin progress bar used by the Command screen.
class GmBar extends StatelessWidget {
  const GmBar({
    super.key,
    required this.percent,
    required this.color,
    this.height = 4,
    this.glow = false,
  });

  final int percent;
  final Color color;
  final double height;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: const Color(0x1AFFFFFF),
        borderRadius: BorderRadius.circular(height / 2),
      ),
      clipBehavior: Clip.none,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: percent / 100),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: v.clamp(0.0, 1.0),
            child: Container(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(height / 2),
                boxShadow: glow
                    ? [BoxShadow(color: color.withValues(alpha: 0.53), blurRadius: 8)]
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
