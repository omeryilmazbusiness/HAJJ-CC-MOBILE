import 'package:material_ui/material_ui.dart';

import '../data/mock_data.dart';
import '../models/field_models.dart';
import '../models/permissions.dart';

/// State of the field screens for one signed-in role, on sample data.
///
/// Offers an action only when the role holds the backend permission for it:
/// - take an issue, send its fix for the GPM's approval, or mark it blocked
///   so it goes one level up (`qms.issue.manage`);
/// - tick a checklist (`checklist.submit`), finish a task with a photo
///   (`task.submit_test`), check the team's work (`task.verify`);
/// - report an issue (`qms.issue.create`);
/// - publish an announcement (`announcement.publish`).
class FieldController extends ChangeNotifier {
  FieldController({required this.role, List<String>? permissions})
    : permissions = {
        ...permissions ?? role.defaultPermissions,
        // Steps of the approved screens that the backend's default roles do
        // not grant yet (see [Permission.campManager], [Permission.amir]).
        if (role == Role.cm) Permission.taskVerify,
        if (role == Role.amir) Permission.taskSubmitTest,
      };

  final Role role;
  final Set<String> permissions;

  List<Issue> _issues = List.of(MockData.issues);
  List<FieldTask> _tasks = List.of(MockData.tasks);
  List<News> _news = List.of(MockData.news);
  String? _place;
  int _count = 0;

  bool can(String permission) => permissions.contains(permission);
  bool get isAmir => role == Role.amir;
  Person get me => personById(role.name)!;

  /// The person this role reports to; null is the GPM.
  Person? get boss {
    final up = role.superior;
    return up == null ? null : personById(up.name);
  }

  static Person? personById(String id) {
    for (final p in MockData.people) {
      if (p.id == id) return p;
    }
    return null;
  }

  // Scope ------------------------------------------------------------------

  bool _inScope(String region, String camp) => switch (role) {
    Role.gm => true,
    Role.sup => region == me.region,
    _ => camp == me.camp,
  };

  /// What lies one level below: regions, camps or blocks.
  List<Place> get places => switch (role) {
    Role.gm => MockData.regions,
    Role.sup => MockData.camps,
    _ => MockData.blocks,
  };

  /// The chosen region, camp or block; null is all of them.
  Place? get place {
    for (final p in places) {
      if (p.id == _place) return p;
    }
    return null;
  }

  void selectPlace(String? id) {
    _place = id;
    notifyListeners();
  }

  bool _inPlace(String region, String camp, String block) =>
      _place == null ||
      _place ==
          switch (role) {
            Role.gm => region,
            Role.sup => camp,
            _ => block,
          };

  Score get score => MockData.totals[role]!;

  List<Person> get team => [
    for (final p in MockData.people)
      if (switch (role) {
        Role.gm => p.role != Role.gm,
        Role.sup => p.region == me.region && p.role != Role.sup,
        Role.cm => p.role == Role.amir && p.camp == me.camp,
        Role.amir => false,
      })
        p,
  ]..sort((a, b) => a.score.compareTo(b.score));

  // Issues -----------------------------------------------------------------

  /// Every issue this role sees; [filtered] keeps the chosen place only.
  List<Issue> issues({bool filtered = false}) => [
    for (final i in _issues)
      if ((isAmir ? i.reporter == me.id : _inScope(i.region, i.camp)) &&
          (!filtered || _inPlace(i.region, i.camp, i.block)))
        i,
  ];

  Issue? issue(String id) {
    for (final i in _issues) {
      if (i.id == id) return i;
    }
    return null;
  }

  bool isMine(Issue i) => i.isActive && i.holder == role;
  int get myIssueCount => issues().where(isMine).length;

  bool canAct(Issue i) =>
      !isAmir && isMine(i) && can(Permission.qmsIssueManage);

  /// An Amir may push their own report until the Camp Manager takes it.
  bool canSendUp(Issue i) =>
      isAmir &&
      i.reporter == me.id &&
      i.status == IssueStatus.open &&
      i.holder == Role.cm &&
      !i.blocks.any((b) => b.role == Role.amir) &&
      can(Permission.qmsIssueCreate);

  void _change(String id, Issue Function(Issue) change) {
    _issues = [for (final i in _issues) i.id == id ? change(i) : i];
    notifyListeners();
  }

  void takeIssue(String id) {
    final i = issue(id);
    if (i == null || !canAct(i) || i.status != IssueStatus.open) return;
    _change(id, (i) => i.copyWith(status: IssueStatus.working));
  }

  /// Sends the fix to the GPM. Needs a photo of the fixed state; a video
  /// alone is not enough.
  bool sendFix(String id, List<Shot> shots, String note) {
    final i = issue(id);
    if (i == null ||
        !canAct(i) ||
        i.status != IssueStatus.working ||
        !shots.any((s) => !s.isVideo)) {
      return false;
    }
    final text = note.trim();
    _change(
      id,
      (i) => i.copyWith(
        status: IssueStatus.inReview,
        fix: List.unmodifiable(shots),
        note: text.isEmpty ? null : text,
        reply: () => null,
      ),
    );
    return true;
  }

  /// Marks the issue blocked and hands it to the next one in the chain.
  bool block(String id, T reason) {
    final i = issue(id);
    if (i == null || !(canAct(i) || canSendUp(i)) || reason.en.trim().isEmpty) {
      return false;
    }
    _change(
      id,
      (i) => i.copyWith(
        holder: () => role.superior,
        blocks: [...i.blocks, Block(role, reason, const T('Now', 'الآن'))],
      ),
    );
    return true;
  }

  bool get canReport => can(Permission.qmsIssueCreate);

  Issue? report({
    required Problem problem,
    required Severity severity,
    required List<Shot> shots,
    String spot = '',
    String note = '',
  }) {
    if (!canReport || !shots.any((s) => !s.isVideo)) return null;
    final where = spot.trim(), text = note.trim();
    final issue = Issue(
      id: 'own-${++_count}',
      title: problem.label,
      detail: T.same(text),
      icon: problem.icon,
      severity: severity,
      status: IssueStatus.open,
      holder: Role.cm,
      region: me.region,
      camp: me.camp ?? '',
      block: 'C',
      spot: where.isEmpty ? const T('Block C', 'المجمع C') : T.same(where),
      firm: problem.firm,
      reporter: me.id,
      ago: const T('Now', 'الآن'),
      used: 1,
      left: switch (severity) {
        Severity.critical => const T('24h left', 'باقي 24 س'),
        Severity.high => const T('48h left', 'باقي 48 س'),
        _ => const T('72h left', 'باقي 72 س'),
      },
      photo: shots.firstWhere((s) => !s.isVideo),
    );
    _issues = [issue, ..._issues];
    notifyListeners();
    return issue;
  }

  // Tasks ------------------------------------------------------------------

  List<FieldTask> tasks({bool filtered = false}) => [
    for (final t in _tasks)
      if ((isAmir ? t.assignee == me.id : _inScope(t.region, t.camp)) &&
          (!filtered || _inPlace(t.region, t.camp, t.block)))
        t,
  ];

  FieldTask? task(String id) {
    for (final t in _tasks) {
      if (t.id == id) return t;
    }
    return null;
  }

  List<FieldTask> openTasksOf(Person p) => [
    for (final t in _tasks)
      if (t.assignee == p.id && t.status == TaskStatus.open) t,
  ];

  int openIssuesOf(Person p) => _issues
      .where(
        (i) =>
            i.status != IssueStatus.solved &&
            switch (p.role) {
              Role.amir => i.reporter == p.id,
              Role.cm => i.camp == p.camp,
              _ => i.region == p.region,
            },
      )
      .length;

  bool canTick(FieldTask t) =>
      t.assignee == me.id &&
      t.status == TaskStatus.open &&
      can(Permission.checklistSubmit);

  /// Only the person doing the task finishes it, once every item is ticked.
  bool canFinish(FieldTask t) =>
      t.assignee == me.id &&
      t.status == TaskStatus.open &&
      can(Permission.taskSubmitTest);

  bool canVerify(FieldTask t) =>
      t.checker == me.id &&
      t.status == TaskStatus.toCheck &&
      can(Permission.taskVerify);

  void _changeTask(String id, FieldTask Function(FieldTask) change) {
    _tasks = [for (final t in _tasks) t.id == id ? change(t) : t];
    notifyListeners();
  }

  void toggleCheck(String id, int index) {
    final t = task(id);
    if (t == null || !canTick(t)) return;
    final list = [
      for (final (i, c) in t.checklist.indexed)
        i == index ? Check(c.label, !c.done) : c,
    ];
    final done = list.where((c) => c.done).length;
    _changeTask(
      id,
      (t) => t.copyWith(
        checklist: list,
        progress: (done / list.length * 100).round(),
      ),
    );
  }

  bool finishTask(String id, List<Shot> shots) {
    final t = task(id);
    if (t == null ||
        !canFinish(t) ||
        t.unticked > 0 ||
        !shots.any((s) => !s.isVideo)) {
      return false;
    }
    _changeTask(
      id,
      (t) => t.copyWith(
        status: TaskStatus.toCheck,
        progress: 100,
        late: false,
        due: const T('Sent now', 'أُرسل الآن'),
        photos: List.unmodifiable(shots),
      ),
    );
    return true;
  }

  bool verifyTask(String id) {
    final t = task(id);
    if (t == null || !canVerify(t)) return false;
    _changeTask(
      id,
      (t) => t.copyWith(status: TaskStatus.done, due: const T('Done', 'منجزة')),
    );
    return true;
  }

  // Announcements ----------------------------------------------------------

  List<News> get news => List.unmodifiable(_news);
  News? get unread {
    for (final n in _news) {
      if (!n.read) return n;
    }
    return null;
  }

  bool get canPublish => can(Permission.announcementPublish);

  void markRead(String id) {
    _news = [for (final n in _news) n.id == id ? n.asRead() : n];
    notifyListeners();
  }

  bool publish({
    required String title,
    required String body,
    required bool urgent,
  }) {
    if (!canPublish || title.trim().isEmpty) return false;
    _news = [
      News(
        id: 'own-news-${++_count}',
        title: T.same(title.trim()),
        body: T.same(body.trim()),
        time: const T('Now', 'الآن'),
        urgent: urgent,
        read: true,
      ),
      ..._news,
    ];
    notifyListeners();
    return true;
  }
}
