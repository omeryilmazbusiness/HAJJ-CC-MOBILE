import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/phone/phone.dart';
import '../../auth/models/auth_models.dart';
import '../data/field_api.dart';
import '../data/field_mapper.dart';
import '../data/outbox.dart';
import '../models/field_models.dart';
import '../models/permissions.dart';
import 'field_controller.dart';

/// The field screens on real data from HAJJ-CC-BE, which already keeps to the
/// scope of the signed-in user.
///
/// Reads everything once, then every [_every] what has changed, everything
/// but the places again every [_fresh], and the places, which are many and
/// hardly change, every [_freshPlaces] or when somebody asks.
///
/// What was read stays on the phone, so the app opens without a connection,
/// and what somebody does there waits in the [Outbox] until it can be sent.
class LiveFieldController extends FieldController {
  LiveFieldController({
    required super.role,
    required this._api,
    required List<String> permissions,
    required this.userId,
    required Phone phone,
    this._keeps = true,
    this.onSessionLost,
    DateTime Function()? clock,
  }) : _map = FieldMapper(clock: clock),
       _phone = phone,
       _box = Outbox(phone, userId),
       super.base(permissions: permissions.toSet()) {
    _life = AppLifecycleListener(
      onHide: () => _timer?.cancel(),
      onShow: () => unawaited(_poll()),
    );
    _events = phone.events.listen((e) {
      if (e == 'wake') unawaited(_poll());
    });
    unawaited(_start());
  }

  static const _every = Duration(seconds: 30);
  static const _fresh = Duration(minutes: 5);
  static const _freshPlaces = Duration(hours: 1);

  /// How long a step is waited for before it goes on by itself.
  static const _patience = Duration(seconds: 25);

  /// How long somebody looks at a waiting button, once the step is kept on the
  /// phone: after that it goes out behind their back.
  static const _glance = Duration(seconds: 2);

  static const _overlap = Duration(seconds: 10);

  /// Signed links change with every answer; one is kept while it works, so no
  /// picture loads twice.
  static const _keepLinks = Duration(minutes: 10);

  /// A file that nothing names is cleared out of the storage after a while.
  static const _keepFiles = Duration(hours: 12);

  final FieldApi _api;
  final String userId;
  final Phone _phone;
  final Outbox _box;

  /// Whether what was read may stay on the phone.
  final bool _keeps;
  late final StreamSubscription<String> _events;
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
  List<Json> _rawSuperiors = const [];
  List<Json> _rawUsers = const [];
  Json _progress = const {};
  List<Person> _superiors = const [];
  List<Person> _people = const [];
  PlaceScores _scores = PlaceScores();
  List<Json> _feed = const [];
  final _rawIssues = <String, Json>{};
  final _rawTasks = <String, Json>{};
  final _details = <String, TaskDetail>{};

  /// The state of the task that its details belong to.
  final _detailOf = <String, Object?>{};
  final _waiting = <Waiting>[];

  /// With what waits on top: what the screens are made of.
  var _shownIssues = <String, Json>{};
  var _shownDetails = <String, TaskDetail>{};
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
    unawaited(_events.cancel());
    super.dispose();
  }

  // Keeping ----------------------------------------------------------------

  Future<void> _start() async {
    try {
      _waiting.addAll(await _box.read());
      if (_keeps) await _open();
      _wants = await _phone.read('no_news') == null;
    } catch (_) {
      // Nothing is kept here; the backend has it.
    }
    if (!_gone) await _poll();
  }

  /// Shows what was there the last time.
  Future<void> _open() async {
    final world = await _phone.read('world:$userId');
    final data = await _phone.read('data:$userId');
    if (_gone || world == null || data == null) return;
    final w = jsonDecode(world.json) as Json, d = jsonDecode(data.json) as Json;
    List<Json> rows(Json of, String key) => (of[key] as List).cast<Json>();
    _setWorld([
      for (final k in ['sectors', 'regions', 'camps', 'tents']) rows(w, k),
    ]);
    _map.hours = d['hours'] as Json;
    _me = d['me'] as Json;
    _rawSuperiors = rows(d, 'superiors');
    _rawUsers = rows(d, 'users');
    _progress = d['progress'] as Json;
    _feed = rows(d, 'feed');
    _take(_rawIssues, rows(d, 'issues'), null);
    _take(_rawTasks, rows(d, 'tasks'), null);
    for (final MapEntry(:key, :value) in (d['details'] as Json).entries) {
      final x = value as Json;
      _details[key] = (units: rows(x, 'units'), evidence: rows(x, 'evidence'));
      _detailOf[key] = x['of'];
    }
    _arrange();
    _stale = true;
    _load = LoadState.ready;
    _show();
  }

  Future<void> _keepWorld() => _keep('world', {
    'sectors': [..._map.sectors.values],
    'regions': [..._map.regions.values],
    'camps': [..._map.camps.values],
    'tents': [..._map.tents.values],
  });

  Future<void> _keepData() => _keep('data', {
    'hours': _map.hours,
    'me': _me,
    'superiors': _rawSuperiors,
    'users': _rawUsers,
    'progress': _progress,
    'feed': _feed,
    'issues': [..._rawIssues.values],
    'tasks': [..._rawTasks.values],
    'details': {
      for (final MapEntry(:key, :value) in _details.entries)
        key: {
          'units': value.units,
          'evidence': value.evidence,
          'of': _detailOf[key],
        },
    },
  });

  Future<void> _keep(String what, Json data) async {
    if (!_keeps || _gone) return;
    try {
      await _phone.write('$what:$userId', jsonEncode(data));
    } catch (_) {
      // The app works without; it only opens slower.
    }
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
    final before = (_load, _stale);
    try {
      await _flush().timeout(_patience, onTimeout: () {});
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
      if (_lost(e)) return;
      _stale = _load == LoadState.ready;
      if (!_stale) _load = LoadState.failed;
    }
    if (_gone) return;
    // Without news only the times on the screen have to go on.
    final shown = _shownAt;
    if (_dirty ||
        before != (_load, _stale) ||
        shown == null ||
        _map.now.difference(shown) >= const Duration(seconds: 55)) {
      _show();
    }
    if (!_stale && _load == LoadState.ready) unawaited(_afterwards());
    _timer = Timer(_every, () => unawaited(_poll()));
  }

  bool _lost(Object e) {
    final lost =
        e is AuthApiError && e.code == AuthErrorCode.invalidRefreshToken;
    if (lost) onSessionLost?.call();
    return lost;
  }

  /// What nobody has to wait for: the lists of my own tasks, for where there
  /// is no connection, and this phone's notifications.
  Future<void> _afterwards() async {
    var more = false;
    try {
      await _registerPhone();
      for (final MapEntry(key: id, value: x) in [..._rawTasks.entries]) {
        final mine = x['assignee_id'] == _me['id'] || x['assignee_id'] == null;
        final open = !const {'done', 'cancelled'}.contains(x['status']);
        if (!mine || !open || _detailOf[id] == x['updated_at']) continue;
        if (_gone) return;
        await _readDetail(id);
        _dirty = more = true;
      }
    } catch (_) {
      // The next look tries again.
    }
    if (!_dirty || _gone) return;
    _dirty = false;
    if (more) _show();
    await _keepData();
  }

  /// When the screens were last made.
  DateTime? _shownAt;

  /// Something was read that the phone has not kept yet.
  bool _dirty = false;

  void _setWorld(List<List<Json>> world) {
    final [s, r, c, t] = world;
    _map
      ..sectors = FieldMapper.byId(s)
      ..regions = FieldMapper.byId(r)
      ..camps = FieldMapper.byId(c)
      ..tents = FieldMapper.byId(t);
  }

  void _arrange() {
    permissions = (_me['permissions'] as List).cast<String>().toSet();
    _scores = PlaceScores(_progress);
    _superiors = [for (final s in _rawSuperiors) _map.superior(_photo(s))];
    _people = [
      for (final u in _rawUsers)
        if (u['status'] != 'disabled')
          ?_map.person(
            _photo(u),
            (u['assignments'] as List).cast<Json>(),
            _scores,
          ),
    ];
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
    if (world.isNotEmpty) {
      _setWorld(world);
      _world = _map.now;
      unawaited(_keepWorld());
    }
    _whole = _map.now;
    _map.hours = company['issue_hours'] as Json? ?? const {};
    _me = me;
    _progress = progress;
    _rawSuperiors = superiors;
    _rawUsers = users;
    _arrange();
    _feed = feed;
    _rawIssues.clear();
    _rawTasks.clear();
    _newestIssue = _take(_rawIssues, issues, null);
    _newestTask = _take(_rawTasks, tasks, null);
    _details.removeWhere((id, _) => !_rawTasks.containsKey(id));
    _dirty = true;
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
    _dirty |=
        changed.isNotEmpty ||
        jsonEncode(feed) != jsonEncode(_feed) ||
        issues.any(
          (i) => _rawIssues[i['id']]?['updated_at'] != i['updated_at'],
        );
    _newestIssue = _take(_rawIssues, issues, _newestIssue);
    _newestTask = _take(_rawTasks, tasks, _newestTask);
    _feed = feed;
    if (changed.isEmpty) return;
    _scores = PlaceScores(_progress = await _api.progress());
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
    _detailOf[id] = _rawTasks[id]?['updated_at'];
  }

  String _link(String url) {
    final key = Uri.parse(url).path, old = _links[key], now = _map.now;
    if (old != null && old.till.isAfter(now)) return old.url;
    _links[key] = (url: url, till: now.add(_keepLinks));
    return url;
  }

  Json _photo(Json person) => switch (person['photo_url']) {
    final String url => {...person, 'photo_url': _link(url)},
    _ => person,
  };

  /// Makes what the screens show out of what was read.
  void _show() {
    if (_gone || _me.isEmpty) return;
    _shownAt = _map.now;
    _mine = _map.person(_photo(_me), _grants, _scores, as: role)!;
    _places = _readPlaces();
    final feed = _withWaiting();
    _issues = [for (final x in _shownIssues.values) ?_issueOf(x)]
      ..sort((a, b) => _madeOf(b.id).compareTo(_madeOf(a.id)));
    _tasks = [for (final x in _rawTasks.values) ?_taskOf(x)];
    String shown(Json item) {
      final a = item['announcement'] as Json;
      return (a['published_at'] ?? a['created_at']) as String;
    }

    _news = [
      for (final n in [...feed]..sort((a, b) => shown(b).compareTo(shown(a))))
        _map.news(n),
    ];
    notifyListeners();
  }

  String _madeOf(String issue) => _shownIssues[issue]!['created_at'] as String;

  static const _levels = {
    Role.cm: 'manager',
    Role.sup: 'region_supervisor',
    Role.gm: 'sector_gm',
  };
  static const _waits = T('Waits for a connection', 'بانتظار الاتصال');

  /// Puts what waits on top of what the backend said, as it will be there.
  /// Returns the announcements.
  List<Json> _withWaiting() {
    final issues = {..._rawIssues}, details = {..._details};
    final read = <String>{};
    for (final w in _waiting) {
      if (w.refused != null) continue;
      final at = w.at.toUtc().toIso8601String(), x = issues[w.about];
      Json log(String action) => {
        'action': action,
        'by_role': _levels[role],
        'note': w.data['note'] ?? '',
        'round': 0,
        'created_at': at,
      };
      switch (w.work) {
        case Work.report:
          issues[w.about] ??= {
            ...w.data,
            'id': w.about,
            'status': 'open',
            'effective_severity': w.data['severity'],
            'reported_by': _me['id'],
            'recipients': const [
              {'kind': 'manager'},
            ],
            'camp_name': _map.campNumber(w.data['camp_id'] as String?),
            'region_name': _map.regionName(w.data['region_id'] as String?).en,
            'tent_number': _map.tents[w.data['tent_id']]?['number'],
            'created_at': at,
            'updated_at': at,
          };
        case Work.take when x != null && x['status'] == 'open':
          issues[w.about] = {...x, 'status': 'in_progress'};
        case Work.fix when x != null:
          issues[w.about] = {
            ...x,
            'status': 'resolved',
            'resolved_at': at,
            'log': [...?x['log'] as List?, log('submitted')],
          };
        case Work.block when x != null:
          issues[w.about] = {
            ...x,
            'status': 'blocked',
            'held_by': _levels[next],
            'log': [...?x['log'] as List?, log('blocked')],
          };
        case Work.finish:
          final d = details[w.about];
          if (d == null) continue;
          details[w.about] = (
            units: [
              for (final u in d.units)
                u['id'] == w.data['unit']
                    ? {...u, 'status': 'ready_to_test', 'return_note': ''}
                    : u,
            ],
            evidence: d.evidence,
          );
        case Work.read:
          read.add(w.about);
        case _:
      }
    }
    _shownIssues = issues;
    _shownDetails = details;
    return [
      for (final n in _feed)
        read.contains((n['announcement'] as Json)['id'])
            ? {...n, 'acknowledged_at': n['acknowledged_at'] ?? ''}
            : n,
    ];
  }

  Issue? _issueOf(Json x) {
    var i = _map.issue(x, _link);
    if (i == null) return null;
    for (final w in _waiting) {
      if (w.about != i!.id || w.refused != null) continue;
      if (w.work == Work.report) {
        i = i.copyWith(
          shots: w.shots,
          photo: w.shots.where((s) => !s.isVideo).firstOrNull,
        );
      } else if (w.work == Work.fix) {
        i = i.copyWith(fix: w.shots);
      }
      i = i.copyWith(left: _waits);
    }
    return i;
  }

  FieldTask? _taskOf(Json x) {
    final id = x['id'] as String, units = _shownDetails[id]?.units ?? const [];
    final mine = _waiting.where(
      (w) => w.work == Work.finish && w.about == id && w.refused == null,
    );
    final t = _map.task(
      mine.isNotEmpty && !units.any(_toDo)
          ? {...x, 'status': 'ready_to_test'}
          : x,
      checker: _checkerOf(x),
      detail: _shownDetails[id],
      keep: _link,
    );
    if (t == null || mine.isEmpty) return t;
    return t.copyWith(
      due: _waits,
      late: false,
      photos: [...t.photos, for (final w in mine) ...w.shots],
    );
  }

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
  Firm? firmOf(Issue i) => FieldMapper.firm(_shownIssues[i.id] ?? const {});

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
      _lost(e);
      if (e.statusCode == 409) {
        // Somebody else was there first.
        await look().catchError((_) {});
      }
      throw FieldFailure(_words(e));
    }
    // The step is taken; a lost answer comes with the next look.
    await look().catchError((_) {});
    unawaited(_keepData());
  }

  // Sending ----------------------------------------------------------------

  @override
  List<Waiting> get waiting => List.unmodifiable(_waiting);

  Future<void>? _sending;

  /// Keeps a step on the phone and sends it. Answers true when the backend
  /// has it, or will get it as soon as there is a connection.
  Future<bool> _do(Waiting w) async {
    var kept = true;
    try {
      await _box.add(w);
    } catch (_) {
      kept = false;
    }
    _waiting.add(w);
    // What goes out already may be before this was added.
    Future<void> out() async {
      await _sending;
      if (_waiting.contains(w)) await _flush();
    }

    final going = out();
    await going.timeout(
      kept ? _glance : _patience,
      onTimeout: () => going.then((_) => _show()).ignore(),
    );
    final T? why = w.refused;
    if (why != null || _waiting.contains(w) && !kept) {
      await _drop(w);
      _show();
      throw FieldFailure(why ?? _noConnection);
    }
    _show();
    return true;
  }

  Future<void> _drop(Waiting w) async {
    _waiting.remove(w);
    await _box.remove(w).catchError((_) {});
  }

  /// Sends what waits, in the order it was done.
  Future<void> _flush() =>
      _sending ??= _sendAll().whenComplete(() => _sending = null);

  Future<void> _sendAll() async {
    for (final w in [..._waiting]) {
      if (w.refused != null || !_waiting.contains(w)) continue;
      try {
        await _send(w);
        await _drop(w);
      } on AuthApiError catch (e) {
        if (_lost(e) || e.statusCode == 0) return;
        // The server is busy: later, and nothing overtakes it.
        if (e.statusCode == 429 || e.statusCode >= 500) return;
        w.refused = _words(e);
        await _box.update(w).catchError((_) {});
      } catch (_) {
        // Would fail the same way every time, and hold up the rest.
        w.refused = _failed;
        await _box.update(w).catchError((_) {});
      }
      await _look(w).catchError((_) {});
      if (_gone) return;
      _show();
      unawaited(_keepData());
    }
  }

  /// Reads how things stand where something was done.
  Future<void> _look(Waiting w) async {
    final id = w.about;
    switch (w.work) {
      case Work.read:
        _feed = await _api.feed();
      case Work.finish:
        _rawTasks[id] = await _api.task(id);
        await _readDetail(id);
      case Work.report when w.refused != null:
        break;
      case _:
        _rawIssues[id] = await _api.issue(id);
    }
  }

  /// How often somebody did this with an issue, as its log says.
  static int _times(Json issue, String action) => (issue['log'] as List? ?? [])
      .where((e) => (e as Json)['action'] == action)
      .length;

  Future<void> _send(Waiting w) async {
    final id = w.about;
    // An answer may have been lost: then the step is taken already.
    Future<void> once(Future<void> step, String action) async {
      try {
        await step;
      } on AuthApiError catch (e) {
        if (e.statusCode != 409) rethrow;
        final now = await _api.issue(id);
        if (_times(now, action) <= (w.data['times'] as int)) rethrow;
      }
    }

    switch (w.work) {
      case Work.report:
        final photos = await _upload(w);
        Json made;
        try {
          made = await _api.createIssue({
            for (final k in const [
              'id',
              'title',
              'description',
              'severity',
              'item',
              'scope_kind',
              'scope_id',
            ])
              k: k == 'id' ? id : w.data[k],
            'photos': photos,
          });
        } on AuthApiError catch (e) {
          if (e.statusCode != 409) rethrow;
          made = await _api.issue(id).catchError((_) => throw e);
        }
        _rawIssues[id] = made;
      case Work.take:
        await _api.startIssue(id);
      case Work.fix:
        final photos = await _upload(w);
        await once(
          _api.submitIssue(id, w.data['note'] as String, photos),
          'submitted',
        );
      case Work.block:
        await once(_api.blockIssue(id, w.data['note'] as String), 'blocked');
      case Work.finish:
        final unit = w.data['unit'] as String;
        final photos = await _upload(w, unit: unit);
        try {
          for (; w.posted < photos.length; w.posted++) {
            await _api.addEvidence(id, unit, photos[w.posted]);
          }
          await _api.sendUnit(id, unit);
        } on AuthApiError catch (e) {
          await _box.update(w).catchError((_) {});
          if (e.statusCode != 409) rethrow;
          final units = await _api.units(id);
          if (!units.any((u) => u['id'] == unit && FieldMapper.isSent(u))) {
            rethrow;
          }
        }
      case Work.read:
        await _api.acknowledge(id);
    }
  }

  /// Puts the files into the storage, one by one. What is there stays, so a
  /// bad connection gets on with every try.
  Future<List<Json>> _upload(Waiting w, {String? unit}) async {
    // The storage clears out what nothing has named for a while.
    if (w.sent.any((f) => _map.now.difference(_sentAt(f)) > _keepFiles)) {
      w
        ..sent.clear()
        ..posted = 0;
    }
    for (final s in w.shots.skip(w.sent.length)) {
      final file = unit == null
          ? await _api.upload(s)
          : await _api.upload(s, task: w.about, unit: unit);
      w.sent.add({...file, 'at': _map.now.toUtc().toIso8601String()});
      await _box.update(w).catchError((_) {});
    }
    return [for (final f in w.sent) Map.of(f)..remove('at')];
  }

  static DateTime _sentAt(Json file) => DateTime.parse(file['at'] as String);

  Waiting _new(
    Work work,
    String about,
    T title, {
    Json data = const {},
    List<Shot> shots = const [],
    String? id,
  }) => Waiting(
    id: id ?? _newId(),
    work: work,
    about: about,
    title: title,
    at: _map.now,
    data: data,
    shots: shots,
  );

  @override
  Future<void> sendAgain(Waiting w) async {
    w.refused = null;
    await _box.update(w).catchError((_) {});
    _show();
    await _flush();
    _show();
  }

  @override
  Future<void> forget(Waiting w) async {
    await _drop(w);
    _show();
  }

  // This phone -------------------------------------------------------------

  bool _wants = true;
  bool _registered = false;

  @override
  Phone get phone => _phone;

  @override
  bool get notifies => _wants && _phone.notifyState == NotifyState.allowed;

  @override
  Future<void> setNotifies(bool on) async {
    if (on && _phone.notifyState == NotifyState.ask) {
      await _phone.allowNotify();
    }
    _wants = on;
    notifyListeners();
    try {
      if (on) {
        await _phone.remove('no_news');
        await _registerPhone();
      } else {
        await _phone.write('no_news', '');
        _registered = false;
        await _phone.unsubscribe();
        await _api.removeDevice(await _deviceId());
      }
    } catch (_) {
      // Tried again with the next look; without the subscription nothing comes.
    }
  }

  Future<String> _deviceId() async {
    final had = await _phone.read('device');
    if (had != null) return had.json;
    final id = _newId();
    await _phone.write('device', id);
    return id;
  }

  /// Tells the backend where to send the news of this session, and in which
  /// language: the one the phone is set to.
  Future<void> _registerPhone() async {
    if (_registered || !notifies) return;
    try {
      final sub = await _phone.subscribe(await _api.pushKey());
      await _api.saveDevice(await _deviceId(), {
        'endpoint': sub.endpoint,
        'p256dh': sub.p256dh,
        'auth': sub.auth,
        'language': _phone.language,
      });
      _registered = true;
    } catch (_) {
      // The next look tries again.
    }
  }

  @override
  Future<bool> bring(String kind, String id) async {
    try {
      switch (kind) {
        case 'issue':
          _rawIssues[id] = await _api.issue(id);
        case 'task':
          _rawTasks[id] = await _api.task(id);
          await _readDetail(id);
        case 'announcement':
          _feed = await _api.feed();
      }
      _show();
    } catch (_) {
      // Then what is there has to do.
    }
    return switch (kind) {
      'issue' => issue(id) != null,
      'task' => task(id) != null,
      _ => kind == 'announcement',
    };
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

  static const _noConnection = T(
    'No connection. Try again.',
    'لا يوجد اتصال. حاول مرة أخرى.',
  );

  static const _failed = T(
    'That did not work. Try again.',
    'لم ينجح ذلك. حاول مرة أخرى.',
  );

  static T _words(AuthApiError e) => switch (e.statusCode) {
    0 => _noConnection,
    409 => const T(
      'This has changed. Look again.',
      'تغيّر الوضع. راجع مرة أخرى.',
    ),
    403 || 404 => const T('You cannot do this here.', 'لا يمكنك ذلك هنا.'),
    429 => const T(
      'Too many tries. Wait a minute.',
      'محاولات كثيرة. انتظر دقيقة.',
    ),
    _ => _failed,
  };

  static bool _hasPhoto(List<Shot> shots) => shots.any((s) => !s.isVideo);

  // Issues -----------------------------------------------------------------

  @override
  Iterable<Issue> get allIssues => _issues;

  @override
  Future<bool> takeIssue(String id) async {
    final i = issue(id);
    if (i == null || !canAct(i) || i.status != IssueStatus.open) return false;
    return _do(_new(Work.take, id, i.title));
  }

  @override
  Future<bool> sendFix(String id, List<Shot> shots, String note) async {
    final i = issue(id);
    if (i == null || !canAct(i) || !_hasPhoto(shots)) return false;
    return _do(
      _new(
        Work.fix,
        id,
        i.title,
        shots: shots,
        data: {
          'note': note.trim(),
          'times': _times(_rawIssues[id] ?? const {}, 'submitted'),
        },
      ),
    );
  }

  @override
  Future<bool> block(String id, T reason) async {
    final i = issue(id), text = reason.en.trim();
    if (i == null || !canAct(i) || text.isEmpty) return false;
    return _do(
      _new(
        Work.block,
        id,
        i.title,
        data: {
          'note': text,
          'times': _times(_rawIssues[id] ?? const {}, 'blocked'),
        },
      ),
    );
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
    final id = _newId();
    await _do(
      _new(
        Work.report,
        id,
        problem.label,
        shots: shots,
        data: {
          'title': problem.label.en,
          'description': [
            spot.trim(),
            note.trim(),
          ].where((s) => s.isNotEmpty).join('\n'),
          'severity': severity.name,
          'item': problem.item,
          'scope_kind': at['scope_type'],
          'scope_id': at['scope_id'],
          for (final k in ['sector_id', 'region_id', 'camp_id', 'tent_id'])
            k: at[k],
        },
      ),
    );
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
    ...?_shownDetails[task]?.units.where(where),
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
    return _do(
      _new(
        Work.finish,
        id,
        t.title,
        data: {'unit': unit},
        shots: [
          for (final s in shots)
            if (!s.isVideo) s,
        ],
      ),
    );
  }

  @override
  Future<bool> verifyTask(String id) async {
    final t = task(id);
    if (t == null || !canVerify(t)) return false;
    await _step(() async {
      for (final u in _units(id, _ready)) {
        await _api.verifyUnit(id, u['id'] as String);
      }
      _scores = PlaceScores(_progress = await _api.progress());
    }, task: id);
    return true;
  }

  @override
  List<Check> toCheck(FieldTask t) => [
    for (final u in _units(t.id, _ready))
      Check(_map.placeName(u), true, id: u['id'] as String),
  ];

  @override
  Future<bool> returnTask(String id, String note, {Set<String>? places}) async {
    final t = task(id), why = note.trim();
    if (t == null || why.isEmpty || !canVerify(t)) return false;
    await _step(() async {
      for (final u in _units(id, _ready)) {
        final unit = u['id'] as String;
        if (places?.contains(unit) ?? true) {
          await _api.returnUnit(id, unit, why);
        }
      }
    }, task: id);
    return true;
  }

  // Announcements ----------------------------------------------------------

  @override
  List<News> get news => _news;

  @override
  Future<bool> markRead(String id) async {
    return _do(
      _new(
        Work.read,
        id,
        _news.where((n) => n.id == id).firstOrNull?.title ?? const T('', ''),
      ),
    );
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
