import '../data/mock_data.dart';
import '../models/field_models.dart';
import '../models/permissions.dart';
import 'field_controller.dart';

/// The field screens on sample data, for the offline demo and the tests.
class SampleFieldController extends FieldController {
  SampleFieldController({required super.role, List<String>? permissions})
    : super.base(permissions: {...permissions ?? role.defaultPermissions});

  List<Issue> _issues = List.of(MockData.issues);
  List<FieldTask> _tasks = List.of(MockData.tasks);
  List<News> _news = List.of(MockData.news);
  int _count = 0;

  @override
  bool get isLive => false;

  @override
  Person get me => personById(role.name)!;

  @override
  Person get boss => personById(role.superior?.name ?? MockData.gpm.id)!;

  @override
  Person? person(String id) => personById(id);

  static Person? personById(String id) {
    for (final p in [MockData.gpm, ...MockData.people]) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  Firm? firmOf(Issue i) => MockData.firms[i.firm];

  bool _inScope(String region, String camp) => switch (role) {
    Role.gm => true,
    Role.sup => region == me.region,
    _ => camp == me.camp,
  };

  @override
  List<Place> get places => switch (role) {
    Role.gm => MockData.regions,
    Role.sup => MockData.camps,
    _ => MockData.blocks,
  };

  @override
  List<Place> campsOf(Place region) =>
      region.id == 'iq' ? MockData.camps : const [];

  @override
  Score get score => MockData.totals[role]!;

  @override
  List<int> trend(Program program) => MockData.trends[program]!;

  @override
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

  @override
  Iterable<Issue> get allIssues => _issues.where(
    (i) => isAmir ? i.reporter == me.id : _inScope(i.region, i.camp),
  );

  /// An Amir may push their own report until the Camp Manager takes it.
  @override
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

  @override
  Future<bool> takeIssue(String id) async {
    final i = issue(id);
    if (i == null || !canAct(i) || i.status != IssueStatus.open) return false;
    _change(id, (i) => i.copyWith(status: IssueStatus.working));
    return true;
  }

  @override
  Future<bool> sendFix(String id, List<Shot> shots, String note) async {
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

  @override
  Future<bool> block(String id, T reason) async {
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

  @override
  Future<Issue?> report({
    required Problem problem,
    required Severity severity,
    required List<Shot> shots,
    String place = '',
    String spot = '',
    String note = '',
  }) async {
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

  @override
  Iterable<FieldTask> get allTasks => _tasks.where(
    (t) => isAmir ? t.assignee == me.id : _inScope(t.region, t.camp),
  );

  @override
  bool canTick(FieldTask t, Check c) =>
      t.assignee == me.id &&
      t.status == TaskStatus.open &&
      can(Permission.checklistSubmit);

  @override
  bool canVerify(FieldTask t) =>
      t.checker == me.id &&
      t.status == TaskStatus.toCheck &&
      can(Permission.taskVerify);

  void _changeTask(String id, FieldTask Function(FieldTask) change) {
    _tasks = [for (final t in _tasks) t.id == id ? change(t) : t];
    notifyListeners();
  }

  @override
  Future<bool> toggleCheck(String id, int index) async {
    final t = task(id);
    if (t == null || !canTick(t, t.checklist[index])) return false;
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
    return true;
  }

  @override
  Future<bool> finishTask(String id, List<Shot> shots, {Check? check}) async {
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

  @override
  Future<bool> verifyTask(String id) async {
    final t = task(id);
    if (t == null || !canVerify(t)) return false;
    _changeTask(
      id,
      (t) => t.copyWith(status: TaskStatus.done, due: const T('Done', 'منجزة')),
    );
    return true;
  }

  @override
  Future<bool> returnTask(String id, String note, {Set<String>? places}) async {
    final t = task(id);
    if (t == null || note.trim().isEmpty || !canVerify(t)) return false;
    _changeTask(id, (t) => t.copyWith(status: TaskStatus.open));
    return true;
  }

  // Announcements ----------------------------------------------------------

  @override
  List<News> get news => List.unmodifiable(_news);

  @override
  Future<bool> markRead(String id) async {
    _news = [for (final n in _news) n.id == id ? n.asRead() : n];
    notifyListeners();
    return true;
  }

  @override
  Future<bool> publish({
    required String title,
    required String body,
    required bool urgent,
  }) async {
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
