import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/models/auth_models.dart';
import '../data/field_api.dart';
import '../data/field_mapper.dart';
import '../models/field_models.dart';
import '../models/permissions.dart';
import 'field_controller.dart';

/// The field screens on real data from HAJJ-CC-BE, which already keeps to the
/// scope of the signed-in user.
///
/// Reads everything once, then every [_every] what has changed, everything
/// but the places again every [_fresh], and the places, which are many and
/// hardly change, every [_freshPlaces] or when somebody asks.
class LiveFieldController extends FieldController {
  LiveFieldController({
    required super.role,
    required this._api,
    required List<String> permissions,
    this.onSessionLost,
    DateTime Function()? clock,
  }) : _map = FieldMapper(clock: clock),
       super.base(permissions: permissions.toSet()) {
    _life = AppLifecycleListener(
      onHide: () => _timer?.cancel(),
      onShow: () => unawaited(_poll()),
    );
    unawaited(_poll());
  }

  static const _every = Duration(seconds: 30);
  static const _fresh = Duration(minutes: 5);
  static const _freshPlaces = Duration(hours: 1);
  static const _overlap = Duration(seconds: 10);

  /// Signed links change with every answer; one is kept while it works, so no
  /// picture loads twice.
  static const _keepLinks = Duration(minutes: 10);

  final FieldApi _api;
  final FieldMapper _map;
  final VoidCallback? onSessionLost;
  late final AppLifecycleListener _life;

  Timer? _timer;
  Future<void>? _asking;
  bool _gone = false;
  LoadState _load = LoadState.loading;
  bool _stale = false;
  DateTime? _whole;
  DateTime? _world;
  DateTime? _newestIssue;
  DateTime? _newestTask;

  Json _me = const {};
  List<Person> _superiors = const [];
  List<Person> _people = const [];
  PlaceScores _scores = PlaceScores();
  List<Json> _feed = const [];
  final _rawIssues = <String, Json>{};
  final _rawTasks = <String, Json>{};
  final _details = <String, TaskDetail>{};
  final _links = <String, ({String url, DateTime till})>{};

  late Person _mine;
  List<Place> _places = const [];
  List<Issue> _issues = const [];
  List<FieldTask> _tasks = const [];
  List<News> _news = const [];

  @override
  bool get isLive => true;
  @override
  LoadState get load => _load;
  @override
  bool get isStale => _stale;

  @override
  void dispose() {
    _gone = true;
    _timer?.cancel();
    _life.dispose();
    super.dispose();
  }

  // Reading ----------------------------------------------------------------

  /// Reads everything again, as somebody asked for it.
  @override
  Future<void> refresh() async {
    await _asking;
    _whole = null;
    _world = null;
    if (_load == LoadState.failed) {
      _load = LoadState.loading;
      notifyListeners();
    }
    await _poll();
  }

  Future<void> _poll() =>
      _asking ??= _read().whenComplete(() => _asking = null);

  Future<void> _read() async {
    _timer?.cancel();
    try {
      final last = _whole;
      if (last == null || _map.now.difference(last) > _fresh) {
        await _readAll();
      } else {
        await _readNews();
      }
      _stale = false;
      _load = LoadState.ready;
    } catch (e) {
      if (_gone) return;
      if (e is AuthApiError && e.code == AuthErrorCode.invalidRefreshToken) {
        onSessionLost?.call();
        return;
      }
      _stale = _load == LoadState.ready;
      if (!_stale) _load = LoadState.failed;
    }
    if (_gone) return;
    _show();
    _timer = Timer(_every, () => unawaited(_poll()));
  }

  Future<void> _readAll() async {
    final seen = _world;
    final places = seen == null || _map.now.difference(seen) > _freshPlaces;
    final [me, company, progress] = await Future.wait([
      _api.me(),
      _api.company(),
      _api.progress(),
    ]);
    final [superiors, feed, issues, tasks, users, ...world] = await Future.wait(
      [
        _api.superiors(),
        _api.feed(),
        _api.issues(),
        _api.tasks(),
        isAmir ? Future.value(const <Json>[]) : _api.users(),
        if (places) ...[
          _api.sectors(),
          _api.regions(),
          _api.camps(),
          _api.tents(),
        ],
      ],
    );
    if (world case [final s, final r, final c, final t]) {
      _map
        ..sectors = FieldMapper.byId(s)
        ..regions = FieldMapper.byId(r)
        ..camps = FieldMapper.byId(c)
        ..tents = FieldMapper.byId(t);
      _world = _map.now;
    }
    _whole = _map.now;
    _map.hours = company['issue_hours'] as Json? ?? const {};
    _me = me;
    permissions = (me['permissions'] as List).cast<String>().toSet();
    _scores = PlaceScores(progress);
    _superiors = [for (final s in superiors) _map.superior(_photo(s))];
    _people = [
      for (final u in users)
        if (u['status'] != 'disabled')
          ?_map.person(
            _photo(u),
            (u['assignments'] as List).cast<Json>(),
            _scores,
          ),
    ];
    _feed = feed;
    _rawIssues.clear();
    _rawTasks.clear();
    _newestIssue = _take(_rawIssues, issues, null);
    _newestTask = _take(_rawTasks, tasks, null);
  }

  Future<void> _readNews() async {
    final [issues, tasks, feed] = await Future.wait([
      _api.issues(_newestIssue?.subtract(_overlap)),
      _api.tasks(_newestTask?.subtract(_overlap)),
      _api.feed(),
    ]);
    final changed = [
      for (final t in tasks)
        if (_rawTasks[t['id']]?['updated_at'] != t['updated_at'])
          t['id'] as String,
    ];
    _newestIssue = _take(_rawIssues, issues, _newestIssue);
    _newestTask = _take(_rawTasks, tasks, _newestTask);
    _feed = feed;
    if (changed.isEmpty) return;
    _scores = PlaceScores(await _api.progress());
    for (final id in changed) {
      if (_details.containsKey(id)) await _readDetail(id);
    }
  }

  static DateTime? _take(
    Map<String, Json> into,
    List<Json> rows,
    DateTime? newest,
  ) {
    for (final x in rows) {
      into[x['id'] as String] = x;
      final at = DateTime.parse(x['updated_at'] as String);
      if (newest == null || at.isAfter(newest)) newest = at;
    }
    return newest;
  }

  Future<void> _readDetail(String id) async {
    final units = await _api.units(id), evidence = await _api.evidence(id);
    _details[id] = (units: units, evidence: evidence);
  }

  String _keep(String url) {
    final key = Uri.parse(url).path, old = _links[key], now = _map.now;
    if (old != null && old.till.isAfter(now)) return old.url;
    _links[key] = (url: url, till: now.add(_keepLinks));
    return url;
  }

  Json _photo(Json person) => switch (person['photo_url']) {
    final String url => {...person, 'photo_url': _keep(url)},
    _ => person,
  };

  /// Makes what the screens show out of what was read.
  void _show() {
    if (_gone || _me.isEmpty) return;
    _mine = _map.person(_photo(_me), _grants, _scores, as: role)!;
    _places = _readPlaces();
    _issues = [for (final x in _rawIssues.values) ?_map.issue(x, _keep)]
      ..sort((a, b) => _madeOf(b.id).compareTo(_madeOf(a.id)));
    _tasks = [
      for (final x in _rawTasks.values)
        ?_map.task(
          x,
          checker: _checkerOf(x),
          detail: _details[x['id']],
          keep: _keep,
        ),
    ];
    String shown(Json item) {
      final a = item['announcement'] as Json;
      return (a['published_at'] ?? a['created_at']) as String;
    }

    _news = [
      for (final n in [..._feed]..sort((a, b) => shown(b).compareTo(shown(a))))
        _map.news(n),
    ];
    notifyListeners();
  }

  String _madeOf(String issue) => _rawIssues[issue]!['created_at'] as String;

  /// Who looks after the work of the one doing it.
  String _checkerOf(Json task) {
    final who = task['assignee_id'];
    if (who == _me['id']) return boss?.id ?? 'gpm';
    final p = who is String ? person(who) : null;
    var up = p?.role?.superior;
    while (p != null && up != null) {
      if (up == role) return me.id;
      for (final x in _people) {
        if (x.role == up && _covers(x, p.region, p.camp)) return x.id;
      }
      up = up.superior;
    }
    return p == null ? '' : 'gpm';
  }

  static bool _covers(Person boss, String region, String? camp) =>
      switch (boss.role) {
        Role.gm => true,
        Role.sup => boss.region == region,
        _ => boss.camp == camp,
      };

  // People and places ------------------------------------------------------

  List<Json> get _grants => FieldMapper.grantsOf(
    (_me['roles'] as List? ?? const []).cast<Json>(),
    role,
  );

  @override
  Person get me => _mine;

  @override
  Person? get boss => _superiors.firstOrNull;

  @override
  Role? get next => _superiors.isEmpty ? role.superior : boss!.role;

  @override
  Person? person(String id) {
    if (id == _me['id']) return me;
    for (final p in _people.followedBy(_superiors)) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  List<Person> get team => [
    for (final p in _people)
      if (p.id != _me['id'] && p.role!.index < role.index) p,
  ]..sort((a, b) => a.score.compareTo(b.score));

  @override
  Firm? firmOf(Issue i) => FieldMapper.firm(_rawIssues[i.id] ?? const {});

  bool _within(Json row, String key) =>
      _grants.any((g) => g[key] != null && g[key] == row[key]);

  List<Place> _placesIn(
    Map<String, Json> rows,
    bool Function(Json row) where,
    T Function(String id) name, {
    String Function(String id)? short,
  }) => [
    for (final MapEntry(key: id, value: r) in rows.entries)
      if (where(r))
        Place(id, name(id), _scores.of([id]).total, short?.call(id)),
  ]..sort((a, b) => a.score - b.score);

  @override
  List<Place> get places => _places;

  List<Place> _readPlaces() => switch (role) {
    Role.gm => _placesIn(
      _map.regions,
      (r) => _within(r, 'sector_id'),
      _map.regionName,
    ),
    Role.sup => _campsWhere((c) => _within(c, 'region_id')),
    _ => _placesIn(
      _map.tents,
      (t) => _within(t, role == Role.cm ? 'camp_id' : 'id'),
      _map.tentName,
      short: _map.tentNumber,
    ),
  };

  List<Place> _campsWhere(bool Function(Json) where) => _placesIn(
    _map.camps,
    where,
    (id) => FieldMapper.camp(_map.campNumber(id)),
    short: _map.campNumber,
  );

  @override
  List<Place> campsOf(Place region) =>
      _campsWhere((c) => c['region_id'] == region.id);

  @override
  List<Place> get reportPlaces => [
    for (final g in _grants)
      Place(
        g['scope_id'] as String,
        g['tent_id'] != null
            ? _map.tentName(g['tent_id'] as String)
            : _map.placeName(g),
        0,
      ),
  ];

  @override
  Score get score => _scores.all;

  @override
  List<int> trend(Program program) => _scores.trend(program);

  // Acting -----------------------------------------------------------------

  /// Takes a step in the backend, then shows how things stand there.
  Future<void> _step(
    Future<void> Function() act, {
    String? issue,
    String? task,
  }) async {
    Future<void> look() async {
      if (issue != null) _rawIssues[issue] = await _api.issue(issue);
      if (task != null) {
        _rawTasks[task] = await _api.task(task);
        await _readDetail(task);
      }
      _show();
    }

    try {
      await act();
    } on AuthApiError catch (e) {
      if (e.code == AuthErrorCode.invalidRefreshToken) onSessionLost?.call();
      if (e.statusCode == 409) {
        // Somebody else was there first.
        await look().catchError((_) {});
      }
      throw FieldFailure(_words(e));
    }
    // The step is taken; a lost answer comes with the next look.
    await look().catchError((_) {});
  }

  /// What was sent last without an answer that it arrived. The very same sent
  /// again keeps its id, so that the backend does not make it twice.
  ({List<Object?> what, String id})? _unsure;

  String _idFor(List<Object?> what) {
    final last = _unsure;
    if (last != null && listEquals(last.what, what)) return last.id;
    final id = _newId();
    _unsure = (what: what, id: id);
    return id;
  }

  static final _random = Random.secure();

  /// A random UUID (version 4).
  static String _newId() {
    final b = [for (var i = 0; i < 16; i++) _random.nextInt(256)];
    b[6] = b[6] & 0x0f | 0x40;
    b[8] = b[8] & 0x3f | 0x80;
    final hex = [for (final x in b) x.toRadixString(16).padLeft(2, '0')].join();
    return [
      hex.substring(0, 8),
      hex.substring(8, 12),
      hex.substring(12, 16),
      hex.substring(16, 20),
      hex.substring(20),
    ].join('-');
  }

  static T _words(AuthApiError e) => switch (e.statusCode) {
    0 => const T('No connection. Try again.', 'لا يوجد اتصال. حاول مرة أخرى.'),
    409 => const T(
      'This has changed. Look again.',
      'تغيّر الوضع. راجع مرة أخرى.',
    ),
    403 || 404 => const T('You cannot do this here.', 'لا يمكنك ذلك هنا.'),
    429 => const T(
      'Too many tries. Wait a minute.',
      'محاولات كثيرة. انتظر دقيقة.',
    ),
    _ => const T(
      'That did not work. Try again.',
      'لم ينجح ذلك. حاول مرة أخرى.',
    ),
  };

  static bool _hasPhoto(List<Shot> shots) => shots.any((s) => !s.isVideo);

  // Issues -----------------------------------------------------------------

  @override
  Iterable<Issue> get allIssues => _issues;

  @override
  Future<bool> takeIssue(String id) async {
    final i = issue(id);
    if (i == null || !canAct(i) || i.status != IssueStatus.open) return false;
    await _step(() => _api.startIssue(id), issue: id);
    return true;
  }

  @override
  Future<bool> sendFix(String id, List<Shot> shots, String note) async {
    final i = issue(id);
    if (i == null || !canAct(i) || !_hasPhoto(shots)) return false;
    await _step(
      () async => _api.submitIssue(id, note.trim(), await _api.upload(shots)),
      issue: id,
    );
    return true;
  }

  @override
  Future<bool> block(String id, T reason) async {
    final i = issue(id), text = reason.en.trim();
    if (i == null || !canAct(i) || text.isEmpty) return false;
    await _step(() => _api.blockIssue(id, text), issue: id);
    return true;
  }

  @override
  bool get canReport =>
      super.canReport && _load == LoadState.ready && _grants.isNotEmpty;

  @override
  Future<Issue?> report({
    required Problem problem,
    required Severity severity,
    required List<Shot> shots,
    String place = '',
    String spot = '',
    String note = '',
  }) async {
    if (!canReport || !_hasPhoto(shots)) return null;
    final at = _grants.firstWhere(
      (g) => g['scope_id'] == place,
      orElse: () => _grants.first,
    );
    final title = problem.label.en;
    final description = [
      spot.trim(),
      note.trim(),
    ].where((s) => s.isNotEmpty).join('\n');
    final id = _idFor([
      title,
      description,
      severity,
      at['scope_id'],
      for (final s in shots) s.bytes,
    ]);
    await _step(() async {
      final photos = await _api.upload(shots);
      Json made;
      try {
        made = await _api.createIssue({
          'id': id,
          'title': title,
          'description': description,
          'severity': severity.name,
          'item': problem.item,
          'scope_kind': at['scope_type'],
          'scope_id': at['scope_id'],
          'photos': photos,
        });
      } on AuthApiError catch (e) {
        if (e.statusCode != 409) rethrow;
        // The first try had arrived; only its answer was lost.
        made = await _api.issue(id).catchError((_) => throw e);
      }
      _unsure = null;
      _rawIssues[id] = made;
      _rawIssues[id] = await _api.issue(id).catchError((_) => made);
    });
    return issue(id);
  }

  // Tasks ------------------------------------------------------------------

  @override
  Iterable<FieldTask> get allTasks => _tasks;

  @override
  Future<void> openTask(String id) async {
    try {
      await _readDetail(id);
      _show();
    } on AuthApiError {
      // The page shows what the list knows.
    }
  }

  List<Json> _units(String task, bool Function(Json) where) => [
    ...?_details[task]?.units.where(where),
  ];

  static bool _ready(Json unit) => unit['status'] == 'ready_to_test';
  static bool _toDo(Json unit) =>
      !FieldMapper.isSent(unit) && unit['status'] != 'cancelled';

  @override
  bool get ticksWithPhoto => true;

  @override
  bool canTick(FieldTask t, Check c) => !c.done && canFinish(t);

  /// A task without a name on it is open to everybody who sees it.
  @override
  bool canFinish(FieldTask t) =>
      (t.assignee.isEmpty || t.assignee == me.id) &&
      can(Permission.taskSubmitTest) &&
      _units(t.id, _toDo).isNotEmpty;

  /// Nobody checks their own work or that of somebody above them.
  bool _mayCheck(Object? who) =>
      who != me.id && !_superiors.any((s) => s.id == who);

  @override
  bool canVerify(FieldTask t) =>
      can(Permission.taskVerify) &&
      _units(t.id, _ready).isNotEmpty &&
      _mayCheck(t.assignee) &&
      (_details[t.id]?.evidence ?? const []).every(
        (e) => _mayCheck(e['uploaded_by']),
      );

  @override
  Future<bool> toggleCheck(String id, int index) async => false;

  @override
  Future<bool> finishTask(String id, List<Shot> shots, {Check? check}) async {
    final t = task(id);
    final unit = check?.id ?? _units(id, _toDo).firstOrNull?['id'] as String?;
    if (t == null || unit == null || !canFinish(t) || !_hasPhoto(shots)) {
      return false;
    }
    await _step(
      () => _api.sendUnit(id, unit, [
        for (final s in shots)
          if (!s.isVideo) s,
      ]),
      task: id,
    );
    return true;
  }

  @override
  Future<bool> verifyTask(String id) async {
    final t = task(id);
    if (t == null || !canVerify(t)) return false;
    await _step(() async {
      for (final u in _units(id, _ready)) {
        await _api.verifyUnit(id, u['id'] as String);
      }
      _scores = PlaceScores(await _api.progress());
    }, task: id);
    return true;
  }

  // Announcements ----------------------------------------------------------

  @override
  List<News> get news => _news;

  @override
  Future<bool> markRead(String id) async {
    await _step(() async {
      await _api.acknowledge(id);
      _feed = await _api.feed();
    });
    return true;
  }

  /// Goes to everybody in my own part of the organization.
  @override
  Future<bool> publish({
    required String title,
    required String body,
    required bool urgent,
  }) async {
    final at = _grants.firstOrNull, name = title.trim(), text = body.trim();
    if (!canPublish || name.isEmpty || at == null) return false;
    final id = _idFor([name, text, urgent, at['scope_id']]);
    await _step(() async {
      try {
        await _api.publish({
          'id': id,
          'title': name,
          // The backend wants a text; the screens leave a repeated one out.
          'body': text.isEmpty ? name : text,
          'priority': urgent ? 'urgent' : 'normal',
          'scope_kind': at['scope_type'],
          for (final key in ['sector_id', 'region_id', 'camp_id'])
            key: ?at[key],
        });
      } on AuthApiError catch (e) {
        // The first try had arrived; only its answer was lost.
        if (e.statusCode != 409) rethrow;
      }
      _unsure = null;
      // Whoever wrote it has read it.
      await _api.acknowledge(id).catchError((_) {});
      _feed = await _api.feed();
    });
    return true;
  }

  // Me ---------------------------------------------------------------------

  @override
  bool get canSetPhoto => true;

  @override
  Future<bool> setPhoto(Uint8List picture) async {
    await _step(() async {
      await _api.setPhoto(picture);
      _me = await _api.me();
    });
    return true;
  }
}
