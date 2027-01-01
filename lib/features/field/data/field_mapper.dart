import '../../auth/state/field_role.dart';
import '../models/field_models.dart';
import 'choices.dart';
import 'countries.dart';
import 'field_api.dart';

/// Turns what the backend answers into what the field screens show.
class FieldMapper {
  FieldMapper({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  DateTime get now => _clock();

  Map<String, Json> sectors = {};
  Map<String, Json> regions = {};
  Map<String, Json> camps = {};
  Map<String, Json> tents = {};
  Json hours = const {};

  static Map<String, Json> byId(List<Json> rows) => {
    for (final r in rows) r['id'] as String: r,
  };

  // Time -------------------------------------------------------------------

  static DateTime? _time(Object? v) => v is String ? DateTime.parse(v) : null;

  static T _span(Duration d) {
    final m = d.inMinutes;
    if (m < 60) return T('${m < 1 ? 1 : m}m', '${m < 1 ? 1 : m} د');
    if (m < 48 * 60) return T('${d.inHours}h', '${d.inHours} س');
    return T('${d.inDays}d', '${d.inDays} ي');
  }

  T ago(DateTime t) {
    final d = now.difference(t);
    return d.inMinutes < 1 ? const T('Now', 'الآن') : _span(d);
  }

  T until(DateTime t) {
    final d = t.difference(now), s = _span(d.abs());
    return d.isNegative
        ? T('${s.en} late', 'متأخر ${s.ar}')
        : T('${s.en} left', 'باقي ${s.ar}');
  }

  // Places -----------------------------------------------------------------

  static const _sectorNames = {
    'ARF': T('Arafat', 'عرفات'),
    'MNA': T('Mina', 'منى'),
  };

  T sectorName(String? id) {
    final s = sectors[id];
    if (s == null) return const T('', '');
    return _sectorNames[s['code']] ?? T.same(s['name'] as String);
  }

  static T country(String name, Object? code) =>
      T(name, countriesAr[code] ?? name);

  T regionName(String? id) {
    final r = regions[id];
    return r == null
        ? const T('', '')
        : country(r['name'] as String, r['country_code']);
  }

  String campNumber(String? id) => camps[id]?['name'] as String? ?? '';
  static T camp(String number) => T('Camp $number', 'المخيم $number');

  static String _pad(int n) => '$n'.padLeft(3, '0');
  String tentNumber(String? id) {
    final n = tents[id]?['number'] as int?;
    return n == null ? '' : _pad(n);
  }

  static T tent(int number) =>
      T('Tent ${_pad(number)}', 'الخيمة ${_pad(number)}');

  T tentName(String id) {
    final n = tents[id]?['number'] as int?;
    return n == null ? const T('Tent', 'الخيمة') : tent(n);
  }

  static T joined(Iterable<T> parts, [String by = ' · ']) {
    final all = parts.where((p) => p.en.isNotEmpty).toList();
    return T(all.map((p) => p.en).join(by), all.map((p) => p.ar).join(by));
  }

  /// A place as deep as [at] says, by its ids.
  T placeName(Json at) {
    final camp = at['camp_id'] as String?, tent = at['tent_id'] as String?;
    if (camp != null) {
      return joined([
        FieldMapper.camp(campNumber(camp)),
        if (tent != null) tentName(tent),
      ]);
    }
    return at['region_id'] != null
        ? regionName(at['region_id'] as String)
        : sectorName(at['sector_id'] as String?);
  }

  // People -----------------------------------------------------------------

  static Role? roleNamed(String name, String scope) =>
      roleFor(fieldLeaderRoleNamed(name, scope));

  static Role? roleFor(FieldLeaderRole? role) => switch (role) {
    FieldLeaderRole.sectorGm => Role.gm,
    FieldLeaderRole.regionSupervisor => Role.sup,
    FieldLeaderRole.campManager => Role.cm,
    FieldLeaderRole.amir => Role.amir,
    null => null,
  };

  static Role? _roleOf(Json grant) =>
      roleNamed(grant['role_name'] as String, grant['scope_type'] as String);

  /// The places where somebody holds [role].
  static List<Json> grantsOf(List<Json> grants, Role role) => [
    for (final g in grants)
      if (_roleOf(g) == role) g,
  ];

  /// Somebody of the field with their highest role; null for anybody else.
  Person? person(Json user, List<Json> grants, PlaceScores scores, {Role? as}) {
    final role =
        as ??
        (grants.map(_roleOf).nonNulls.toList()
              ..sort((a, b) => b.index - a.index))
            .firstOrNull;
    if (role == null) return null;
    final at = grantsOf(grants, role), first = at.firstOrNull ?? const {};
    final tents = {for (final g in at) ?g['tent_id'] as String?};
    final numbers = [for (final t in tents) tentNumber(t)]..sort();
    final score = scores.of({for (final g in at) ?g['scope_id']});
    return Person(
      id: user['id'] as String,
      name: T.same(user['full_name'] as String),
      role: role,
      place: role == Role.amir && tents.length > 1
          ? joined([
              camp(campNumber(first['camp_id'] as String?)),
              T('Tents ${numbers.join(', ')}', 'الخيام ${numbers.join('، ')}'),
            ])
          : joined([for (final g in at) placeName(g)], ', '),
      region: first['region_id'] as String? ?? '',
      camp: first['camp_id'] as String?,
      tents: tents,
      photo: user['photo_url'] as String?,
      online: false,
      phone: user['phone'] as String? ?? '',
      scores: score.programs,
      total: score.total,
    );
  }

  /// Somebody above me: no more is told than how to reach them.
  Person superior(Json s) => Person(
    id: s['id'] as String,
    name: T.same(s['full_name'] as String),
    role: roleNamed(s['role_name'] as String, s['scope_type'] as String),
    place: const T('', ''),
    region: '',
    camp: null,
    photo: s['photo_url'] as String?,
    online: false,
    phone: s['phone'] as String? ?? '',
    scores: const {},
  );

  // Issues -----------------------------------------------------------------

  static const _items = {
    'ac_unit': (T('Air conditioner', 'مكيف الهواء'), 'aircon'),
    'water_point': (T('Water dispenser', 'برادة المياه'), 'water'),
    'power_socket': (T('Power socket', 'مقبس كهرباء'), 'socket'),
    'ceiling_light': (T('Ceiling light', 'إضاءة السقف'), 'bulb'),
    'fire_extinguisher': (T('Fire extinguisher', 'طفاية حريق'), 'extinguisher'),
    'smoke_detector': (T('Smoke detector', 'كاشف دخان'), 'bell'),
    'bunk_bed': (T('Bunk bed', 'سرير بطابقين'), 'broken'),
    'sofa_bed': (T('Sofa bed', 'سرير أريكة'), 'broken'),
    'bedding': (T('Pillow and blanket', 'وسادة وبطانية'), 'missing'),
    'carpet': (T('Carpet', 'السجاد'), 'broken'),
    'shoe_shelf': (T('Shoe shelf', 'رف الأحذية'), 'broken'),
    'fan': (T('Fan', 'مروحة'), 'aircon'),
    'screen': (T('Screen', 'شاشة'), 'electric'),
    'speaker': (T('Speaker', 'مكبر صوت'), 'sound'),
    'mosquito_trap': (T('Mosquito trap', 'مصيدة بعوض'), 'electric'),
    'small_bin': (T('Small bin', 'سلة صغيرة'), 'issue'),
    'large_bin': (T('Large bin', 'حاوية كبيرة'), 'issue'),
    'door': (T('Door', 'الباب'), 'broken'),
    'tent_cover': (T('Tent cover', 'غطاء الخيمة'), 'camp'),
    'cooker': (T('Cooker', 'موقد'), 'fire'),
    'toilet': (T('Toilet cabin', 'مرحاض'), 'toilet'),
    'shower': (T('Shower', 'دش'), 'water'),
    'basin': (T('Basin', 'مغسلة'), 'water'),
    'fridge': (T('Fridge', 'ثلاجة'), 'electric'),
  };

  static const _levels = {
    'manager': Role.cm,
    'region_supervisor': Role.sup,
    'sector_gm': Role.gm,
  };

  static Severity severity(Object? s) => switch (s) {
    'critical' => Severity.critical,
    'high' => Severity.high,
    'low' => Severity.low,
    _ => Severity.normal,
  };

  int _hours(Severity s) {
    final (key, usual) = switch (s) {
      Severity.critical => ('critical', 24),
      Severity.high => ('high', 48),
      Severity.normal => ('medium', 72),
      Severity.low => ('low', 72),
    };
    final h = hours[key] as int? ?? 0;
    return h > 0 ? h : usual;
  }

  T _title(Json x) {
    final title = x['title'] as String, ar = x['title_ar'] as String? ?? '';
    if (ar.isNotEmpty) return T(title, ar);
    // A QR report with only a picture has no name of its own, only its code.
    if (title.startsWith('Report · ')) {
      final thing = _items[x['item']]?.$1;
      return thing == null
          ? const T('Issue with a photo', 'مشكلة بصورة')
          : T('${thing.en}: other issue', '${thing.ar}: مشكلة أخرى');
    }
    for (final p in Choices.problems) {
      if (p.label.en == title) return p.label;
    }
    return T.same(title);
  }

  /// Null for what nobody has to work on: a report whose pictures are still
  /// being checked, and one that was refused.
  Issue? issue(Json x, String Function(String url) keep) {
    final status = switch (x['status']) {
      'open' || 'acknowledged' => IssueStatus.open,
      'in_progress' || 'blocked' => IssueStatus.working,
      'resolved' => IssueStatus.inReview,
      'closed' => IssueStatus.solved,
      _ => null,
    };
    if (status == null) return null;
    final blocked = x['status'] == 'blocked';
    final log = (x['log'] as List<dynamic>? ?? const []).cast<Json>();
    final kinds = {
      for (final r in (x['recipients'] as List<dynamic>? ?? const []))
        (r as Json)['kind'],
    };
    final sent = log.where((e) => e['action'] == 'submitted').length;
    List<Shot> shots(int round) => [
      for (final a in (x['attachments'] as List<dynamic>? ?? const []))
        if (a case {'round': final int r, 'url': final String url}
            when r == round && url.isNotEmpty)
          Shot.url(
            keep(url),
            isVideo: '${a['content_type']}'.startsWith('video/'),
          ),
    ];
    final report = shots(0), fix = sent == 0 ? const <Shot>[] : shots(sent);

    // The steps up since it last came back.
    final back = log.lastIndexWhere((e) => e['action'] == 'returned');
    final work = severity(x['effective_severity']);
    final made = _time(x['created_at'])!;
    final limit = Duration(hours: _hours(work));
    final end = _time(x['resolved_at']) ?? now;
    final tentNo = x['tent_number'] as int?;
    final campNo = x['camp_name'] as String? ?? '';
    final sentNote = log
        .where((e) => e['action'] == 'submitted')
        .lastOrNull?['note'];
    return Issue(
      id: x['id'] as String,
      title: _title(x),
      detail: T.same(x['description'] as String? ?? ''),
      icon: _items[x['item']]?.$2 ?? 'issue',
      severity: work,
      status: status,
      holder: blocked
          ? _levels[x['held_by']]
          : status == IssueStatus.inReview || status == IssueStatus.solved
          ? null
          : [
                  for (final e in _levels.entries)
                    if (kinds.contains(e.key)) e.value,
                ].firstOrNull ??
                Role.gm,
      region: x['region_id'] as String? ?? '',
      camp: x['camp_id'] as String? ?? '',
      block: x['tent_id'] as String? ?? '',
      campName: campNo,
      spot: tentNo != null
          ? tent(tentNo)
          : campNo.isNotEmpty
          ? camp(campNo)
          : country(x['region_name'] as String? ?? '', x['country_code']),
      code: x['source'] == 'qr_public' ? x['place_code'] as String? : null,
      firm: '',
      reporter: x['reported_by'] as String? ?? '',
      ago: ago(made),
      used: (end.difference(made).inMinutes / limit.inMinutes * 100)
          .round()
          .clamp(1, 100),
      left: switch (status) {
        IssueStatus.solved => const T('Solved', 'تم الحل'),
        IssueStatus.inReview => _sent(end),
        _ => until(made.add(limit)),
      },
      photo: report.where((s) => !s.isVideo).firstOrNull ?? const Shot.video(),
      shots: report,
      fix: status == IssueStatus.inReview || status == IssueStatus.solved
          ? fix
          : const [],
      note:
          (status == IssueStatus.inReview || status == IssueStatus.solved) &&
              sentNote is String &&
              sentNote.isNotEmpty
          ? sentNote
          : null,
      blocks: [
        if (blocked)
          for (final e in log.skip(back + 1))
            if (e['action'] == 'blocked')
              Block(
                _levels[e['by_role']] ?? Role.cm,
                reason(e['note'] as String? ?? ''),
                ago(_time(e['created_at'])!),
              ),
      ],
      reply: back >= 0 && !blocked
          ? Reply(
              by: roleLabel(_levels[log[back]['by_role']]),
              text: T.same(log[back]['note'] as String? ?? ''),
              // Round 0: an answer to somebody who was stuck, not a refusal.
              isSolution: log[back]['round'] == 0,
            )
          : null,
    );
  }

  /// A ready reason is kept in English; other words stay as they are.
  static T reason(String note) {
    for (final r in Choices.reasons) {
      if (note == r.label.en) return r.label;
      if (note.startsWith('${r.label.en} · ')) {
        return T(note, note.replaceFirst(r.label.en, r.label.ar));
      }
    }
    return T.same(note);
  }

  static Firm? firm(Json issue) => switch (issue['contractor']) {
    {'name': final String name, 'phone': final String phone} => Firm(
      T.same(name),
      T.same(phone),
      phone,
    ),
    _ => null,
  };

  T _sent(DateTime t) {
    final a = ago(t);
    return a.en == 'Now'
        ? const T('Sent now', 'أُرسل الآن')
        : T('Sent ${a.en} ago', 'أُرسل قبل ${a.ar}');
  }

  // Tasks ------------------------------------------------------------------

  static const programs = {
    'cahiziye': Program.cahiziye,
    'imtithal': Program.imtithal,
    'quality_quantity': Program.quality,
  };

  /// Null for work outside the three programmes and for cancelled work, as on
  /// the GPM's boards. [checker] is filled in by who knows the people.
  FieldTask? task(
    Json x, {
    required String checker,
    TaskDetail? detail,
    required String Function(String url) keep,
  }) {
    final program = programs[x['program']];
    if (program == null || x['status'] == 'cancelled') return null;
    final status = switch (x['status']) {
      'done' => TaskStatus.done,
      'ready_to_test' => TaskStatus.toCheck,
      _ => TaskStatus.open,
    };
    final due = _time(x['breach_at']) ?? _time(x['due_at']);
    final units = detail?.units ?? const <Json>[];
    return FieldTask(
      id: x['id'] as String,
      title: T.same(x['title'] as String),
      program: program,
      status: status,
      assignee: x['assignee_id'] as String? ?? '',
      checker: checker,
      region: x['region_id'] as String? ?? '',
      camp: x['camp_id'] as String? ?? '',
      block: x['tent_id'] as String? ?? '',
      place: placeName(x),
      due: switch (status) {
        TaskStatus.done => const T('Done', 'منجزة'),
        TaskStatus.toCheck => _sent(_time(x['updated_at'])!),
        _ => due == null ? const T('No time limit', 'بلا مهلة') : until(due),
      },
      late: status == TaskStatus.open && due != null && due.isBefore(now),
      progress: x['progress_percent'] as int? ?? 0,
      checklist: units.length < 2
          ? const []
          : [
              for (final u in units)
                if (u['status'] != 'cancelled')
                  Check(
                    // The camp of the task is on the page already.
                    u['tent_id'] != null && u['camp_id'] == x['camp_id']
                        ? tentName(u['tent_id'] as String)
                        : placeName(u),
                    isSent(u),
                    id: u['id'] as String,
                    note: switch (u['status']) {
                      'ready_to_test' => const T(
                        'Waits to be checked',
                        'بانتظار التحقق',
                      ),
                      'blocked' => reason(u['block_reason'] as String? ?? ''),
                      _ => switch (u['return_note']) {
                        final String note when note.isNotEmpty => T.same(note),
                        _ => null,
                      },
                    },
                  ),
            ],
      photos: [
        for (final e in detail?.evidence ?? const <Json>[])
          if (e case {'kind': 'photo', 'url': final String url}
              when url.isNotEmpty)
            Shot.url(keep(url)),
      ],
      // Of a task with many places, each place says it by itself.
      back: switch (units) {
        [{'return_note': final String note}] when note.isNotEmpty => note,
        _ => null,
      },
    );
  }

  static bool isSent(Json unit) =>
      unit['status'] == 'ready_to_test' || unit['status'] == 'done';

  // Announcements ----------------------------------------------------------

  News news(Json item) {
    final a = item['announcement'] as Json;
    final title = a['title'] as String, body = a['body'] as String? ?? '';
    final at = ago(_time(a['published_at']) ?? _time(a['created_at'])!);
    return News(
      id: a['id'] as String,
      title: T.same(title),
      body: T.same(body == title ? '' : body),
      time: at,
      urgent: a['priority'] == 'urgent',
      read: item['acknowledged_at'] != null,
    );
  }
}

/// The places and photos of one task.
typedef TaskDetail = ({List<Json> units, List<Json> evidence});

/// How far the three programmes are, tent by tent (`GET /tasks/progress`).
class PlaceScores {
  PlaceScores([Json answer = const {}])
    : _history = (answer['history'] as List? ?? const []).cast<Json>() {
    for (final r in (answer['places'] as List? ?? const []).cast<Json>()) {
      final p = FieldMapper.programs[r['program']];
      if (p == null) continue;
      final work = (done: r['done'] as int, total: r['total'] as int);
      _add(_everything, p, work);
      for (final key in _levels) {
        if (r[key] case final String id) _add(_sums[id] ??= {}, p, work);
      }
    }
  }

  static const _levels = ['sector_id', 'region_id', 'camp_id', 'tent_id'];

  final List<Json> _history;
  final _everything = <Program, _Work>{};

  /// By the id of a sector, region, camp or tent.
  final _sums = <String, Map<Program, _Work>>{};

  static void _add(Map<Program, _Work> sums, Program p, _Work w) {
    final (:done, :total) = sums[p] ?? (done: 0, total: 0);
    sums[p] = (done: done + w.done, total: total + w.total);
  }

  /// The share of the work that is done and checked; 0 where there is none.
  static int _share(_Work w) =>
      w.total == 0 ? 0 : (w.done / w.total * 100).round();

  static Score _score(Map<Program, _Work> sums) => Score(
    _share((
      done: sums.values.fold(0, (a, w) => a + w.done),
      total: sums.values.fold(0, (a, w) => a + w.total),
    )),
    {for (final p in Program.values) p: _share(sums[p] ?? (done: 0, total: 0))},
  );

  Score get all => _score(_everything);

  /// The score of some places of one level.
  Score of(Iterable<Object?> ids) {
    final sums = <Program, _Work>{};
    for (final id in ids) {
      for (final e in (_sums[id] ?? const <Program, _Work>{}).entries) {
        _add(sums, e.key, e.value);
      }
    }
    return _score(sums);
  }

  /// How a programme stood on each of the last days, the oldest first.
  List<int> trend(Program program) {
    final days = <_Work>[];
    for (final r in _history) {
      if (FieldMapper.programs[r['program']] != program) continue;
      final done = r['done'] as List, total = r['total'] as List;
      for (var i = 0; i < done.length; i++) {
        if (i == days.length) days.add((done: 0, total: 0));
        days[i] = (
          done: days[i].done + (done[i] as int),
          total: days[i].total + (total[i] as int),
        );
      }
    }
    return days.isEmpty ? const [0, 0] : days.map(_share).toList();
  }
}

typedef _Work = ({int done, int total});
