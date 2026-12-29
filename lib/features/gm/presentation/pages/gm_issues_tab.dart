import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/app_locale.dart';
import '../../i18n/gm_strings.dart';
import '../../models/gm_models.dart';
import '../../state/gm_controller.dart';
import '../widgets/gm_motion.dart';
import '../widgets/gm_scaffold_bg.dart';

enum _IssueFilter { all, critical, high, normal, blocked, inReview }

class GmIssuesTab extends StatefulWidget {
  const GmIssuesTab({
    super.key,
    required this.controller,
    required this.localeController,
    required this.onOpenAnnouncements,
    required this.onOpenIssue,
    this.initialRegionFilter,
    this.regionSelectionVersion = 0,
  });

  final GmController controller;
  final LocaleController localeController;
  final VoidCallback onOpenAnnouncements;
  final ValueChanged<GmIssue> onOpenIssue;
  final GmRegion? initialRegionFilter;
  final int regionSelectionVersion;

  @override
  State<GmIssuesTab> createState() => _GmIssuesTabState();
}

class _GmIssuesTabState extends State<GmIssuesTab> {
  bool _assignedToMeOnly = true;
  _IssueFilter _filter = _IssueFilter.all;
  GmRegion? _regionFilter;

  /// Region Supervisor only: filter by camp within the single region.
  String? _campFilter;

  /// Camp Manager only: filter by block within the single camp.
  String? _blockFilter;

  @override
  void initState() {
    super.initState();
    _regionFilter = widget.initialRegionFilter;
  }

  @override
  void didUpdateWidget(covariant GmIssuesTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.regionSelectionVersion != oldWidget.regionSelectionVersion &&
        widget.initialRegionFilter != null) {
      _regionFilter = widget.initialRegionFilter;
      _assignedToMeOnly = false;
    }
  }

  List<GmIssue> get _scopeIssues {
    return widget.controller.issues
        .where((i) => _assignedToMeOnly ? i.assignedToMe : !i.assignedToMe)
        .toList();
  }

  List<GmIssue> get _filteredIssues {
    final list = _scopeIssues.where((i) {
      if (_regionFilter != null && i.region != _regionFilter) return false;
      if (_campFilter != null && i.campName != _campFilter) return false;
      if (_blockFilter != null && i.blockName != _blockFilter) return false;
      switch (_filter) {
        case _IssueFilter.all:
          return true;
        case _IssueFilter.critical:
          return i.severity == GmIssueSeverity.critical &&
              _isOpen(i);
        case _IssueFilter.high:
          return i.severity == GmIssueSeverity.high &&
              _isOpen(i);
        case _IssueFilter.normal:
          return _isNormalOrLow(i) &&
              _isOpen(i);
        case _IssueFilter.blocked:
          return i.isEscalated || i.isBlockedBelow;
        case _IssueFilter.inReview:
          return i.isInReview;
      }
    }).toList();
    // The most urgent work first; what waits for someone else goes last.
    int rank(GmIssue i) => i.isResolved
        ? 20
        : _isOpen(i)
        ? GmIssueSeverity.critical.index - i.severity.index
        : 10 + GmIssueSeverity.critical.index - i.severity.index;
    final order = {for (final (n, i) in list.indexed) i.id: n};
    return list..sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      return byRank != 0 ? byRank : order[a.id]!.compareTo(order[b.id]!);
    });
  }

  /// Camps that have issues in the current scope, in camp-number order.
  List<String> get _scopeCamps {
    final camps = _scopeIssues.map((i) => i.campName).toSet().toList();
    int numberOf(String c) =>
        int.tryParse(RegExp(r'\d+').firstMatch(c)?.group(0) ?? '') ?? 0;
    camps.sort((a, b) => numberOf(a).compareTo(numberOf(b)));
    return camps;
  }

  /// Blocks that have issues in the current scope, in name order.
  List<String> get _scopeBlocks {
    final blocks = _scopeIssues
        .map((i) => i.blockName)
        .whereType<String>()
        .toSet()
        .toList();
    blocks.sort();
    return blocks;
  }

  /// Camp Manager: the single camp as a header, then block tabs.
  Widget _blockFilterStrip(GmStrings s, String camp) {
    final blocks = _scopeBlocks;
    final selected = blocks.contains(_blockFilter) ? _blockFilter : null;
    return GmGlassCard(
      key: const Key('issues_block_filter'),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RegionTab(label: s.campLabel(camp), active: true),
          const Divider(color: GmColors.divider, height: 1),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _RegionTab(
                  label: s.allBlocks,
                  active: selected == null,
                  onTap: () => setState(() => _blockFilter = null),
                ),
                for (final block in blocks)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 4),
                    child: _RegionTab(
                      key: Key('issues_block_$block'),
                      label: s.blockLabel(block),
                      active: selected == block,
                      onTap: () => setState(() => _blockFilter = block),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Region Supervisor: the single region as a header, then camp tabs.
  Widget _campFilterStrip(GmStrings s, GmRegion region) {
    final camps = _scopeCamps;
    final selected = camps.contains(_campFilter) ? _campFilter : null;
    return GmGlassCard(
      key: const Key('issues_camp_filter'),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RegionTab(region: region, label: s.regionName(region), active: true),
          const Divider(color: GmColors.divider, height: 1),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _RegionTab(
                  label: s.allCamps,
                  active: selected == null,
                  onTap: () => setState(() => _campFilter = null),
                ),
                for (final camp in camps)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 4),
                    child: _RegionTab(
                      label: s.isAr ? camp.replaceFirst('Camp', 'المخيم') : camp,
                      active: selected == camp,
                      onTap: () => setState(() => _campFilter = camp),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = GmStrings.of(
      widget.localeController.locale,
      upline: widget.controller.viewer.reportsToRole,
    );
    final singleRegion = widget.controller.viewer.singleRegion;
    final singleCamp = widget.controller.viewer.singleCamp;
    final myCount =
        widget.controller.issues.where((i) => i.assignedToMe).length;
    final teamCount =
        widget.controller.issues.where((i) => !i.assignedToMe).length;

    final scope = _scopeIssues;
    final countAll = scope.length;
    final countCritical = scope
        .where(
          (i) =>
              i.severity == GmIssueSeverity.critical &&
              _isOpen(i),
        )
        .length;
    final countHigh = scope
        .where(
          (i) =>
              i.severity == GmIssueSeverity.high &&
              _isOpen(i),
        )
        .length;
    final countNormal = scope
        .where(
          (i) =>
              _isNormalOrLow(i) &&
              _isOpen(i),
        )
        .length;
    final countBlocked =
        scope.where((i) => i.isEscalated || i.isBlockedBelow).length;
    final countInReview = scope.where((i) => i.isInReview).length;

    final visibleIssues = _filteredIssues;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 128),
      children: gmStagger([
        GmTopBar(
          localeController: widget.localeController,
          unreadAnnouncements: widget.controller.unreadAnnouncementsCount,
          onOpenAnnouncements: widget.onOpenAnnouncements,
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.issuesTitle,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: GmColors.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    s.issuesSubtitle(
                      s.isAr
                          ? widget.controller.viewer.issuesScopeLabelAr
                          : widget.controller.viewer.issuesScopeLabel,
                      widget.controller.totalOpenIssuesInScope,
                    ),
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: GmColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.zero,
              child: GmHeaderActions(
                localeController: widget.localeController,
                unreadAnnouncements: widget.controller.unreadAnnouncementsCount,
                onOpenAnnouncements: widget.onOpenAnnouncements,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Severity, Blocked and In review KPI bar
        GmGlassCard(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          borderRadius: 18,
          child: Row(
            children: [
              _IssueKpiCell(
                icon: Icons.format_list_bulleted_rounded,
                count: countAll,
                label: s.filterAll,
                color: GmColors.textPrimary,
                active: _filter == _IssueFilter.all,
                onTap: () => setState(() => _filter = _IssueFilter.all),
              ),
              _IssueKpiDivider(),
              _IssueKpiCell(
                icon: Icons.warning_amber_rounded,
                count: countCritical,
                label: s.severityCritical,
                color: GmColors.coral,
                active: _filter == _IssueFilter.critical,
                onTap: () => setState(() => _filter = _IssueFilter.critical),
              ),
              _IssueKpiDivider(),
              _IssueKpiCell(
                icon: Icons.warning_amber_rounded,
                count: countHigh,
                label: s.severityHigh,
                color: GmColors.amber,
                active: _filter == _IssueFilter.high,
                onTap: () => setState(() => _filter = _IssueFilter.high),
              ),
              _IssueKpiDivider(),
              _IssueKpiCell(
                icon: Icons.warning_amber_rounded,
                count: countNormal,
                label: s.severityNormalOrLow,
                color: GmColors.sky,
                active: _filter == _IssueFilter.normal,
                onTap: () => setState(() => _filter = _IssueFilter.normal),
              ),
              _IssueKpiDivider(),
              _IssueKpiCell(
                key: const Key('issues_filter_blocked'),
                icon: Icons.block_rounded,
                count: countBlocked,
                label: s.statusBlocked,
                color: GmColors.purple,
                active: _filter == _IssueFilter.blocked,
                onTap: () => setState(() => _filter = _IssueFilter.blocked),
              ),
              _IssueKpiDivider(),
              _IssueKpiCell(
                key: const Key('issues_filter_in_review'),
                icon: Icons.hourglass_top_rounded,
                count: countInReview,
                label: s.statusInReview,
                color: GmColors.sky,
                active: _filter == _IssueFilter.inReview,
                onTap: () => setState(() => _filter = _IssueFilter.inReview),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Scope tabs
        Row(
          children: [
            Expanded(
              child: _IssueScopeTab(
                label: s.assignedToMe(myCount),
                active: _assignedToMeOnly,
                onTap: () => setState(() => _assignedToMeOnly = true),
              ),
            ),
            Expanded(
              child: _IssueScopeTab(
                label: s.myTeamScope(teamCount),
                active: !_assignedToMeOnly,
                onTap: () => setState(() => _assignedToMeOnly = false),
              ),
            ),
          ],
        ),
        const Divider(color: GmColors.divider, height: 1),
        const SizedBox(height: 12),

        // Region filter bar inside rounded glass strip; a single-region
        // Region Supervisor filters by camp instead.
        if (singleCamp != null)
          _blockFilterStrip(s, singleCamp)
        else if (singleRegion != null)
          _campFilterStrip(s, singleRegion)
        else
          GmGlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          borderRadius: 16,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _RegionTab(
                  label: s.allRegions,
                  active: _regionFilter == null,
                  onTap: () => setState(() => _regionFilter = null),
                ),
                const SizedBox(width: 4),
                ...GmRegion.values.map(
                  (r) => Padding(
                    padding: const EdgeInsetsDirectional.only(end: 4),
                    child: _RegionTab(
                      region: r,
                      label: s.regionName(r),
                      active: _regionFilter == r,
                      onTap: () => setState(() => _regionFilter = r),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        if (visibleIssues.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                s.noIssuesMatch,
                style: const TextStyle(
                  fontSize: 14,
                  color: GmColors.textMuted,
                ),
              ),
            ),
          )
        else
          ...visibleIssues.map(
            (issue) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _IssueCard(
                issue: issue,
                strings: s,
                onTap: () => widget.onOpenIssue(issue),
              ),
            ),
          ),
      ]),
    );
  }
}

class _IssueCard extends StatelessWidget {
  const _IssueCard({
    required this.issue,
    required this.strings,
    required this.onTap,
  });

  final GmIssue issue;
  final GmStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final severityColor = issue.isResolved
        ? GmColors.emerald
        : issue.isInReview
        ? GmColors.sky
        : issue.isEscalated || issue.isBlockedBelow
            ? GmColors.purple
            : GmColors.severityColor(issue.severity);

    return GmGlassCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            issue.isResolved
                ? Icons.check_circle_outline_rounded
                : issue.isInReview
                ? Icons.hourglass_top_rounded
                : issue.isEscalated || issue.isBlockedBelow
                ? Icons.block_rounded
                : Icons.warning_amber_rounded,
            color: severityColor,
            size: 28,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.isAr ? issue.titleAr : issue.title,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: GmColors.textPrimary,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  strings.issueStateLabel(issue),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: severityColor,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: GmColors.emerald,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        '${strings.regionName(issue.region)} › ${issue.campName} › ${issue.areaName}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: GmColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: GmColors.textMuted,
          ),
        ],
      ),
    );
  }
}

class _IssueKpiCell extends StatelessWidget {
  const _IssueKpiCell({
    super.key,
    required this.icon,
    required this.count,
    required this.label,
    required this.color,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final int count;
  final String label;
  final Color color;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 19, color: color),
            const SizedBox(height: 6),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: active ? GmColors.textPrimary : GmColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? color : GmColors.textMuted,
              ),
            ),
            ),
            const SizedBox(height: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 2.5,
              width: active ? 42 : 0,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IssueKpiDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 52, color: GmColors.divider);
  }
}

class _IssueScopeTab extends StatelessWidget {
  const _IssueScopeTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? GmColors.sky : GmColors.textMuted,
              ),
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 2.5,
            width: active ? 92 : 0,
            decoration: BoxDecoration(
              color: GmColors.sky,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}

class _RegionTab extends StatelessWidget {
  const _RegionTab({
    super.key,
    required this.label,
    required this.active,
    this.onTap,
    this.region,
  });

  final String label;
  final bool active;
  final VoidCallback? onTap;
  final GmRegion? region;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (region != null) ...[
                  GmRegionFlag(region: region!, width: 22, height: 15),
                  const SizedBox(width: 7),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? GmColors.sky : GmColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 2.5,
            width: active ? 68 : 0,
            decoration: BoxDecoration(
              color: GmColors.sky,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}

bool _isNormalOrLow(GmIssue i) =>
    i.severity == GmIssueSeverity.normal || i.severity == GmIssueSeverity.low;

/// Still the viewer's own work: not sent up, not in review, not finished.
bool _isOpen(GmIssue i) => i.isActionable;
