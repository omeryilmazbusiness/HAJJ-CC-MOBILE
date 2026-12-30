import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/lang.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_icon.dart';
import '../../../core/ui/motion.dart';
import '../../../core/ui/parts.dart';
import '../models/field_models.dart';
import '../pages/issue_page.dart';
import '../pages/task_page.dart';
import '../state/field_controller.dart';
import 'field_scope.dart';

/// A person's picture, with their score around it when [ring] is set.
class Face extends StatelessWidget {
  const Face(
    this.person, {
    super.key,
    this.size = 48,
    this.ring = false,
    this.presence = true,
  });

  final Person person;
  final double size;
  final bool ring;
  final bool presence;

  @override
  Widget build(BuildContext context) {
    final photo = person.image;
    final dot = size > 70 ? 17.0 : 11.0;
    final initials = Center(
      child: Text(
        person.initials,
        style: figure(size * .33, weight: w500, color: const Color(0xFFD7E5F3)),
      ),
    );
    final picture = SizedBox.square(
      dimension: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1D4463), Color(0xFF10233A)],
              ),
            ),
            child: photo == null
                ? initials
                : ClipOval(
                    child: Image(
                      image: photo,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => initials,
                    ),
                  ),
          ),
          if (presence && person.online)
            PositionedDirectional(
              bottom: size > 70 ? size * .05 : 0,
              end: size > 70 ? size * .05 : 0,
              child: Container(
                width: dot,
                height: dot,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.green,
                  border: Border.all(color: AppColors.background, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
    if (!ring) return picture;
    return Ring(
      value: person.score,
      color: AppColors.score(person.score),
      size: size + 11,
      width: 2,
      child: picture,
    );
  }
}

/// The frameless row of every list.
class RowItem extends StatelessWidget {
  const RowItem({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.end,
    this.onTap,
    this.light = AppColors.sky,
    this.minHeight = 70,
    this.gap = 14,
    this.wrapTitle = false,
  });

  final Widget leading;
  final String title;
  final Widget? subtitle;
  final Widget? end;
  final VoidCallback? onTap;
  final Color light;
  final double minHeight;
  final double gap;
  final bool wrapTitle;

  @override
  Widget build(BuildContext context) {
    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            leading,
            SizedBox(width: gap),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: wrapTitle ? 3 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: type(17, weight: w600, line: 23),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    DefaultTextStyle.merge(
                      style: type(14, line: 20, color: AppColors.muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      child: subtitle!,
                    ),
                  ],
                ],
              ),
            ),
            if (end != null) ...[const SizedBox(width: 10), end!],
          ],
        ),
      ),
    );
    return onTap == null ? row : Tap(onTap: onTap, light: light, child: row);
  }
}

class Dot extends StatelessWidget {
  const Dot(this.color, {super.key, this.size = 7});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );
}

/// The state of an issue in a word, as [role] sees it.
({String text, Color color}) issueState(
  BuildContext context,
  Issue i,
  FieldController field,
) {
  final l = context.l;
  if (i.status == IssueStatus.solved) {
    return (text: l('Solved', 'تم الحل'), color: AppColors.green);
  }
  if (i.status == IssueStatus.inReview) {
    return (text: l('In review', 'قيد المراجعة'), color: AppColors.sky);
  }
  if (i.blocks.isNotEmpty) {
    if (i.holder == field.role || field.isAmir && i.holder == Role.cm) {
      return (text: l('Blocked', 'متعذّر'), color: AppColors.purple);
    }
    final who = roleLabel(i.holder);
    return (
      text: l('With ${who.en}', 'لدى ${who.ar}'),
      color: AppColors.purple,
    );
  }
  if (i.reply case final reply?) {
    return reply.isSolution
        ? (text: l('Solution', 'حل من GPM'), color: AppColors.green)
        : (text: l('Sent back', 'أُعيد'), color: AppColors.amber);
  }
  if (i.status == IssueStatus.open) {
    return (text: l('New', 'جديد'), color: i.severity.color);
  }
  return (
    text: l('Working on it', 'قيد المعالجة'),
    color: AppColors.mutedLight,
  );
}

class IssueRow extends StatelessWidget {
  const IssueRow(this.issue, {super.key});

  final Issue issue;

  @override
  Widget build(BuildContext context) {
    final field = context.field, i = issue;
    final state = issueState(context, i, field);
    final color = i.status == IssueStatus.solved
        ? AppColors.green
        : i.severity.color;
    final near = field.role == Role.cm || field.isAmir;
    return RowItem(
      key: Key('issue_${i.id}'),
      light: color,
      onTap: () => context.openField<void>(IssuePage(id: i.id)),
      leading: Hero(
        tag: 'issue-${i.id}',
        child: FittedBox(
          child: Disc(
            i.icon,
            color: color,
            label: context.t(i.severity.label),
            pulse:
                i.severity == Severity.critical && i.status == IssueStatus.open,
          ),
        ),
      ),
      title: context.t(i.title),
      subtitle: Row(
        children: [
          Dot(state.color),
          const SizedBox(width: 7),
          Flexible(
            flex: 3,
            child: Text(state.text, style: TextStyle(color: state.color)),
          ),
          const SizedBox(width: 7),
          Flexible(
            flex: 2,
            child: Text(
              near
                  ? context.t(i.spot)
                  : i.campLabel.isEmpty
                  ? context.t(i.spot)
                  : context.l('Camp ${i.campLabel}', 'المخيم ${i.campLabel}'),
            ),
          ),
        ],
      ),
      end: Text(context.t(i.ago), style: type(14, color: AppColors.mutedLight)),
    );
  }
}

class TaskRow extends StatelessWidget {
  const TaskRow(this.task, {super.key, this.showPerson = true});

  final FieldTask task;
  final bool showPerson;

  @override
  Widget build(BuildContext context) {
    final field = context.field, t = task;
    final color = t.status == TaskStatus.done
        ? AppColors.green
        : t.program.color;
    final who = field.person(t.assignee);
    return RowItem(
      key: Key('task_${t.id}'),
      light: color,
      onTap: () => context.openField<void>(TaskPage(id: t.id)),
      leading: Hero(
        tag: 'task-${t.id}',
        child: FittedBox(
          child: Ring(
            value: t.progress,
            color: color,
            size: 50,
            width: 2.2,
            child: AppIcon(switch (t.status) {
              TaskStatus.open => t.program.icon,
              TaskStatus.toCheck => 'camera',
              TaskStatus.done => 'check',
            }, color: color),
          ),
        ),
      ),
      title: context.t(t.title),
      subtitle: Row(
        children: [
          Flexible(
            child: Text(
              context.t(t.due),
              style: TextStyle(color: t.late ? AppColors.redSoft : null),
            ),
          ),
          if (showPerson && who != null && who.id != field.me.id) ...[
            const SizedBox(width: 7),
            const Dot(Color(0xFF4B5C74), size: 4),
            const SizedBox(width: 7),
            Flexible(child: Text(context.t(who.name))),
          ],
        ],
      ),
      end: t.checklist.isNotEmpty && t.status == TaskStatus.open
          ? Text(
              '${t.ticked}/${t.checklist.length}',
              textDirection: TextDirection.ltr,
              style: figure(
                14,
                weight: FontWeight.w400,
                color: AppColors.mutedLight,
              ),
            )
          : const AppIcon(
              'chevron',
              size: 18,
              turn: true,
              color: AppColors.mutedLight,
            ),
    );
  }
}

/// A list group that folds under its heading.
class Group extends StatefulWidget {
  const Group({
    super.key,
    required this.title,
    required this.color,
    required this.children,
    this.order = 0,
  });

  final String title;
  final Color color;
  final List<Widget> children;

  /// Rows already above this group, so the entrance runs on.
  final int order;

  @override
  State<Group> createState() => _GroupState();
}

class _GroupState extends State<Group> {
  bool _open = true;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Heading(
        widget.title,
        color: widget.color,
        count: '${widget.children.length}',
        open: _open,
        onTap: () => setState(() => _open = !_open),
      ),
      ClipRect(
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 420),
          curve: kEase,
          alignment: Alignment.topCenter,
          heightFactor: _open ? 1 : 0,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 260),
            opacity: _open ? 1 : 0,
            child: Column(
              children: [
                const SizedBox(height: 4),
                for (final (i, w) in widget.children.indexed)
                  Reveal(order: widget.order + i, child: w),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

class AllClear extends StatelessWidget {
  const AllClear({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 80),
    child: Reveal(
      child: Column(
        children: [
          const Disc(
            'check',
            color: AppColors.green,
            size: 110,
            iconSize: 46,
            pulse: true,
          ),
          const SizedBox(height: 10),
          Text(
            context.l('All clear', 'لا شيء هنا'),
            style: type(16, color: AppColors.muted),
          ),
        ],
      ),
    ),
  );
}

/// Back arrow, and a title where the page has no big one.
class BackBar extends StatelessWidget {
  const BackBar({super.key, this.title, this.onBack});

  final String? title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 56,
    child: Row(
      children: [
        IconBtn(
          'back',
          key: const Key('back'),
          label: context.l('Back', 'رجوع'),
          size: 28,
          turn: true,
          color: AppColors.bright,
          onTap: onBack ?? () => Navigator.of(context).maybePop(),
        ),
        if (title != null)
          Expanded(
            child: Text(
              title!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: type(20, weight: w600, color: AppColors.bright),
            ),
          ),
      ],
    ),
  );
}

/// The buttons at the foot of a page, over a fade.
class ActionBar extends StatelessWidget {
  const ActionBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 0,
    right: 0,
    bottom: 0,
    child: Enter(
      delay: const Duration(milliseconds: 260),
      child: Container(
        padding: EdgeInsets.fromLTRB(
          22,
          34,
          22,
          20 + MediaQuery.paddingOf(context).bottom,
        ),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0, .38],
            colors: [Color(0x00080C14), AppColors.background],
          ),
        ),
        child: Row(children: children),
      ),
      builder: (_, a, child) => SlideTransition(
        position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(a),
        child: child,
      ),
    ),
  );
}
