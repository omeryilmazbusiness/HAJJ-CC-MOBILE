import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hajj_cc_mobile/core/config/app_config.dart';
import 'package:hajj_cc_mobile/core/phone/phone.dart';
import 'package:hajj_cc_mobile/core/phone/phone_memory.dart';
import 'package:hajj_cc_mobile/features/auth/data/auth_api_client.dart';
import 'package:hajj_cc_mobile/features/auth/data/token_store.dart';
import 'package:hajj_cc_mobile/features/field/data/choices.dart';
import 'package:hajj_cc_mobile/features/field/data/field_api.dart';
import 'package:hajj_cc_mobile/features/field/models/field_models.dart';
import 'package:hajj_cc_mobile/features/field/state/field_controller.dart';
import 'package:hajj_cc_mobile/features/field/state/live_field_controller.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final _now = DateTime.utc(2027, 5, 14, 12);
String _ago(Duration d) => _now.subtract(d).toIso8601String();
final _photo = Shot.photo(Uint8List.fromList([0xFF, 0xD8, 0xFF]));

/// As much of HAJJ-CC-BE as the screens ask for, with one camp of three tents.
class _Backend {
  _Backend(this.role, this.scope);

  final Role role;
  final Map<String, String> scope;
  final asked = <String>[];
  final bodies = <String, Json>{};
  bool down = false;

  /// The next new record arrives, but its answer does not.
  bool loseAnswer = false;
  final made = <String>[];
  int? refuse;

  /// This one step is refused, as it was taken already.
  String? refuseOnly;

  late final answers = <String, Object>{
    'GET /me': {
      'id': 'me',
      'full_name': 'Ibrahim Kaya',
      'phone': '+966500000001',
      'photo_url': null,
      'permissions': [...role.defaultPermissions],
      'roles': [_grant(role, scope)],
    },
    'GET /me/superiors': _list([
      {
        'id': 'sup',
        'full_name': 'Omar Khalifa',
        'phone': '+966500000002',
        'photo_url': null,
        'role_name': 'Region Supervisor',
        'scope_type': 'region',
      },
    ]),
    'GET /company': {
      'issue_hours': {'critical': 4, 'high': 8, 'medium': 24, 'low': 48},
    },
    'GET /sectors': _list([
      {'id': 's', 'code': 'ARF', 'name': 'Arafat'},
    ]),
    'GET /regions': _list([
      {'id': 'r', 'sector_id': 's', 'name': 'Iraq', 'country_code': 'IQ'},
    ]),
    'GET /camps': _list([
      {'id': 'c', 'sector_id': 's', 'region_id': 'r', 'name': '21/56'},
    ]),
    'GET /tents/brief': _list([
      for (final n in [1, 2, 3])
        {'id': 't$n', 'camp_id': 'c', 'number': n, 'name': ''},
    ]),
    'GET /users': _list([
      {
        'id': 'amir',
        'full_name': 'Ali Hassan',
        'phone': '+966500000003',
        'photo_url': null,
        'status': 'active',
        'assignments': [
          for (final n in [1, 2]) _grant(Role.amir, _tent(n)),
        ],
      },
      {
        'id': 'gone',
        'full_name': 'Left Us',
        'phone': null,
        'photo_url': null,
        'status': 'disabled',
        'assignments': [_grant(Role.amir, _tent(3))],
      },
    ]),
    'GET /tasks/progress': {
      'places': [
        for (final (n, done) in [(1, 3), (2, 1)])
          {
            'sector_id': 's',
            'region_id': 'r',
            'camp_id': 'c',
            'tent_id': 't$n',
            'program': 'cahiziye',
            'total': 4,
            'done': done,
          },
      ],
      'history': [
        {
          'sector_id': 's',
          'program': 'cahiziye',
          'total': [4, 8],
          'done': [1, 4],
        },
      ],
      'limits': <Json>[],
    },
    'GET /announcements/feed': _list([]),
    'GET /qms/issues': _list([]),
    'GET /tasks': _list([]),
  };

  static Json _list(List<Json> items) => {'items': items, 'next_cursor': null};
  static Map<String, String> _tent(int n) => {
    'sector_id': 's',
    'region_id': 'r',
    'camp_id': 'c',
    'tent_id': 't$n',
  };
  static Json _grant(Role role, Map<String, String> at) => {
    'role_name': switch (role) {
      Role.gm => 'Sector GM',
      Role.sup => 'Region Supervisor',
      Role.cm => 'Camp Manager',
      Role.amir => 'Amir',
    },
    'scope_type': switch (role) {
      Role.gm => 'sector',
      Role.sup => 'region',
      Role.cm => 'camp',
      Role.amir => 'tent',
    },
    'scope_id': at.values.last,
    ...at,
  };

  void issue(Json x) {
    answers['GET /qms/issues'] = _list([x]);
    answers['GET /qms/issues/${x['id']}'] = x;
  }

  void task(Json x, List<Json> units, [List<Json> evidence = const []]) {
    answers['GET /tasks'] = _list([x]);
    answers['GET /tasks/${x['id']}'] = x;
    answers['GET /tasks/${x['id']}/units'] = _list(units);
    answers['GET /tasks/${x['id']}/evidence'] = _list(evidence);
  }

  Future<http.Response> _answer(http.Request q) async {
    if (down) throw http.ClientException('no network');
    if (q.url.host == 'bucket') {
      asked.add('PUT bucket');
      return http.Response('', 200);
    }
    final what = '${q.method} ${q.url.path.replaceFirst('/api/v1', '')}';
    asked.add(what);
    if (q.method != 'GET') {
      if (q.headers['content-type']?.startsWith('application/json') ?? false) {
        bodies[what] = jsonDecode(q.body) as Json;
      }
      if (what == 'POST /qms/issues' || what == 'POST /announcements') {
        final id = bodies[what]!['id'] as String;
        if (made.contains(id)) return _json({'code': 'exists'}, 409);
        made.add(id);
        if (answers[what] case final Json x) {
          answers['GET /qms/issues/$id'] = answers[what] = {...x, 'id': id};
        }
        if (loseAnswer) {
          loseAnswer = false;
          throw http.ClientException('answer lost');
        }
      }
      if (what == refuseOnly) return _json({'code': 'taken'}, 409);
      if (refuse case final status?) {
        return _json({'code': 'refused', 'title': 'No'}, status);
      }
      if (what == 'POST /media/uploads') {
        return _json({
          'object_key': 'key-${asked.length}',
          'upload_url': 'http://bucket/x?signature=1',
          'headers': <String, String>{},
        });
      }
    }
    final body = answers[what];
    return body == null
        ? _json({'code': 'route_not_found'}, q.method == 'GET' ? 404 : 200)
        : _json(body);
  }

  static http.Response _json(Object body, [int status = 200]) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  final phone = MemoryPhone();

  Future<LiveFieldController> open({void Function()? onSessionLost}) async {
    final store = MemoryTokenStore();
    await store.saveSession(
      accessToken: 'a',
      accessExpiresAt: _now,
      refreshToken: 'r',
      rememberDevice: false,
    );
    final c = LiveFieldController(
      role: role,
      api: FieldApi(
        AuthApiClient(
          config: const AppConfig(
            apiBaseUrl: 'http://api',
            tenantSlug: 'emaar',
            requiredProfile: '',
          ),
          tokenStore: store,
          httpClient: MockClient(_answer),
        ),
      ),
      permissions: role.defaultPermissions,
      userId: 'me',
      phone: phone,
      onSessionLost: onSessionLost,
      clock: () => _now,
    );
    addTearDown(c.dispose);
    while (c.load == LoadState.loading) {
      await Future<void>.delayed(Duration.zero);
    }
    return c;
  }
}

_Backend _campManager() =>
    _Backend(Role.cm, {'sector_id': 's', 'region_id': 'r', 'camp_id': 'c'});
_Backend _amir() => _Backend(Role.amir, _Backend._tent(1));

Json _issue(String status, {List<Json> log = const [], String heldBy = ''}) => {
  'id': 'i',
  'number': 12,
  'title': 'Water',
  'title_ar': '',
  'description': 'By the door',
  'item': 'water_point',
  'status': status,
  'effective_severity': 'high',
  'source': 'staff',
  'place_code': 'ARF-IRQ-C2156-T002',
  'sector_id': 's',
  'region_id': 'r',
  'camp_id': 'c',
  'tent_id': 't2',
  'region_name': 'Iraq',
  'country_code': 'IQ',
  'camp_name': '21/56',
  'tent_number': 2,
  'reported_by': 'amir',
  'held_by': heldBy,
  'contractor': {'id': 'f', 'name': 'Al Mawrid', 'phone': '+96612'},
  'recipients': [
    {'user_id': 'me', 'kind': 'manager'},
    {'user_id': 'sup', 'kind': 'region_supervisor'},
  ],
  'log': log,
  'attachments': [
    {
      'id': 'a',
      'content_type': 'image/jpeg',
      'url': 'http://bucket/report?signature=1',
      'round': 0,
    },
    {
      'id': 'b',
      'content_type': 'image/jpeg',
      'url': 'http://bucket/fix?signature=1',
      'round': 1,
    },
  ],
  'created_at': _ago(const Duration(hours: 2)),
  'updated_at': _ago(const Duration(hours: 1)),
  'resolved_at': null,
};

Json _log(String action, String role, {String note = '', int round = 0}) => {
  'action': action,
  'by_role': role,
  'by_name': 'Somebody',
  'note': note,
  'round': round,
  'created_at': _ago(const Duration(hours: 1)),
};

Json _task(String status, String? assignee, {int total = 1}) => {
  'id': 'k',
  'title': 'Check cooling',
  'program': 'cahiziye',
  'status': status,
  'assignee_id': assignee,
  'sector_id': 's',
  'region_id': 'r',
  'camp_id': 'c',
  'tent_id': null,
  'due_at': null,
  'breach_at': _ago(const Duration(hours: 3)),
  'units_total': total,
  'progress_percent': 0,
  'created_at': _ago(const Duration(days: 1)),
  'updated_at': _ago(const Duration(hours: 1)),
};

Json _unit(int n, String status) => {
  'id': 'u$n',
  'status': status,
  'block_reason': '',
  'camp_id': 'c',
  'tent_id': 't$n',
};

/// Lets everything that runs by itself come to an end.
Future<void> _settle() async {
  for (var i = 0; i < 200; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('people, places and scores come from the backend', () async {
    final c = await _campManager().open();
    expect(c.load, LoadState.ready);
    expect(c.me.place.ar, 'المخيم 21/56');
    expect(c.boss!.name.en, 'Omar Khalifa');
    expect(c.next, Role.sup);
    expect(c.places.map((p) => (p.short, p.score)), [
      ('003', 0),
      ('002', 25),
      ('001', 75),
    ]);
    expect(c.score.total, 50);
    expect(c.score.programs[Program.imtithal], 0, reason: 'no work, so 0');
    expect(c.trend(Program.cahiziye), [25, 50]);
    // Whoever left is no longer in the team.
    expect(c.team.single.name.en, 'Ali Hassan');
    expect(c.team.single.place.en, 'Camp 21/56 · Tents 001, 002');
    expect(c.team.single.score, 50);
  });

  group('An issue', () {
    test('new for the Camp Manager, with its thing, firm and time', () async {
      final c = await (_campManager()..issue(_issue('open'))).open();
      final i = c.issues().single;
      expect(c.canAct(i), isTrue);
      expect(i.title.ar, 'المياه');
      expect(i.icon, 'water');
      expect(i.spot.en, 'Tent 002');
      expect(i.left.en, '6h left', reason: '8 hours are the company setting');
      expect(c.firmOf(i)!.phone, '+96612');
      expect(c.person(i.reporter)!.name.en, 'Ali Hassan');
      expect(i.fix, isEmpty);
    });

    test('is taken and sent in with its photo', () async {
      final b = _campManager()..issue(_issue('open'));
      final c = await b.open();
      b.issue(_issue('in_progress'));
      expect(await c.takeIssue('i'), isTrue);
      expect(b.asked, contains('POST /qms/issues/i/start'));
      expect(c.issue('i')!.status, IssueStatus.working);

      expect(await c.sendFix('i', const [Shot.video()], ''), isFalse);
      b.issue(_issue('resolved', log: [_log('submitted', 'manager')]));
      expect(await c.sendFix('i', [_photo], ' done '), isTrue);
      expect(b.asked, contains('PUT bucket'));
      final body = b.bodies['POST /qms/issues/i/submit']!;
      expect(body['note'], 'done');
      expect((body['photos'] as List).single['content_type'], 'image/jpeg');
      expect(c.issue('i')!.status, IssueStatus.inReview);
      expect(c.issue('i')!.fix, hasLength(1));
      expect(c.isMine(c.issue('i')!), isFalse);
    });

    test('that is blocked waits one level up and shows why', () async {
      final b = _campManager()..issue(_issue('in_progress'));
      final c = await b.open();
      b.issue(
        _issue(
          'blocked',
          heldBy: 'region_supervisor',
          log: [_log('blocked', 'manager', note: 'No spare part')],
        ),
      );
      expect(await c.block('i', Choices.reasons.first.label), isTrue);
      final i = c.issue('i')!;
      expect(i.holder, Role.sup);
      expect(i.blocks.single.reason.ar, 'لا توجد قطعة');
      expect(c.canAct(i), isFalse);
    });

    test('that came back says whether it was refused or solved', () async {
      for (final (round, solution) in [(1, false), (0, true)]) {
        final log = [
          _log(solution ? 'blocked' : 'submitted', 'manager', round: round),
          _log('returned', 'gpm', note: 'Use the store', round: round),
        ];
        final b = _campManager()..issue(_issue('in_progress', log: log));
        final i = (await b.open()).issues().single;
        expect(i.reply!.isSolution, solution);
        expect(i.reply!.text.en, 'Use the store');
        expect(i.reply!.by.en, 'GPM');
        expect(i.blocks, isEmpty);
        expect(i.holder, Role.cm);
      }
    });

    test(
      'is not shown while its photos are checked or after a refusal',
      () async {
        for (final status in ['pending_verification', 'rejected']) {
          final c = await (_campManager()..issue(_issue(status))).open();
          expect(c.issues(), isEmpty, reason: status);
        }
      },
    );

    test('of an Amir names the thing and the tent', () async {
      final b = _amir();
      final c = await b.open();
      b
        ..issue(_issue('open'))
        ..answers['POST /qms/issues'] = _issue('open');
      final made = await c.report(
        problem: Choices.problems[1],
        severity: Severity.critical,
        shots: [_photo],
        spot: 'By the door',
        note: 'Since noon',
      );
      expect(made!.holder, Role.cm);
      expect(b.asked, isNot(contains('GET /users')), reason: 'not allowed');
      expect(b.bodies['POST /qms/issues'], {
        'id': matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab]')),
        'title': 'Water',
        'description': 'By the door\nSince noon',
        'severity': 'critical',
        'item': 'water_point',
        'scope_kind': 'tent',
        'scope_id': 't1',
        'photos': [
          {'object_key': isA<String>(), 'content_type': 'image/jpeg'},
        ],
      });
    });
  });

  test('sending again after a lost answer makes it only once', () async {
    final b = _amir();
    final c = await b.open();
    b
      ..answers['POST /qms/issues'] = _issue('open')
      ..loseAnswer = true;
    Future<Issue?> send([String note = '']) => c.report(
      problem: Choices.problems[1],
      severity: Severity.high,
      shots: [_photo],
      note: note,
    );
    final first = await send();
    expect(c.waits(first!.id), isTrue);
    await c.refresh();
    expect(c.waiting, isEmpty);
    expect(b.made, [first.id]);
    // The same again later is another report.
    await send();
    expect(b.made, hasLength(2));

    final gm = _Backend(Role.gm, {'sector_id': 's'});
    final g = await gm.open();
    gm.loseAnswer = true;
    Future<bool> publish() =>
        g.publish(title: 'Gate 4', body: '', urgent: false);
    await expectLater(publish(), throwsA(isA<FieldFailure>()));
    expect(await publish(), isTrue);
    expect(gm.made, hasLength(1));
  });

  test('a new tent is there after pulling down', () async {
    final b = _campManager();
    final c = await b.open();
    final tents = (b.answers['GET /tents/brief']! as Json)['items'] as List;
    b.answers['GET /tents/brief'] = _Backend._list([
      ...tents.cast<Json>(),
      {'id': 't4', 'camp_id': 'c', 'number': 4, 'name': ''},
    ]);
    await c.refresh();
    expect(c.places, hasLength(4));
  });

  group('A task', () {
    test('over many tents is done tent by tent', () async {
      final b = _campManager()
        ..task(_task('in_progress', 'me', total: 3), [
          _unit(1, 'ready_to_test'),
          _unit(2, 'open'),
          _unit(3, 'cancelled'),
        ]);
      final c = await b.open();
      await c.openTask('k');
      final t = c.task('k')!;
      expect(t.late, isTrue);
      expect(t.due.en, '3h late');
      expect(t.checker, 'sup');
      expect(t.checklist.map((x) => (x.label.en, x.done)), [
        ('Tent 001', true),
        ('Tent 002', false),
      ]);
      expect(c.canTick(t, t.checklist.first), isFalse);
      expect(await c.finishTask('k', [_photo], check: t.checklist[1]), isTrue);
      expect(
        b.asked,
        containsAllInOrder([
          'PUT bucket',
          'POST /tasks/k/units/u2/evidence',
          'POST /tasks/k/units/u2/submit-test',
        ]),
      );
    });

    test('is checked by the one above, never by who did it', () async {
      for (final (who, by, may) in [
        ('amir', 'amir', true),
        ('me', 'me', false),
        ('amir', 'me', false),
        // Of somebody above.
        ('sup', 'sup', false),
        ('amir', 'sup', false),
      ]) {
        final b = _campManager()
          ..task(
            _task('ready_to_test', who),
            [_unit(1, 'ready_to_test')],
            [
              {
                'kind': 'photo',
                'url': 'http://bucket/e?signature=1',
                'uploaded_by': by,
              },
            ],
          );
        final c = await b.open();
        await c.openTask('k');
        expect(c.task('k')!.photos, hasLength(1));
        expect(await c.verifyTask('k'), may, reason: '$who by $by');
        expect(b.asked.contains('POST /tasks/k/units/u1/verify'), may);
      }
    });
  });

  group('Without a connection', () {
    test('the app opens with what it knew, and work goes out later', () async {
      final b = _campManager()
        ..issue(_issue('in_progress'))
        ..task(_task('open', 'me'), [_unit(1, 'open')]);
      final before = await b.open();
      await _settle();
      b.down = true;
      await before.finishTask('k', [_photo]);
      await before.sendFix('i', [_photo], 'New pump');
      expect(before.issue('i')!.status, IssueStatus.inReview);
      expect(before.task('k')!.status, TaskStatus.toCheck);

      // The app is closed and opened again, still without a connection.
      final c = await b.open();
      expect(c.isStale, isTrue);
      expect(c.me.name.en, 'Ibrahim Kaya');
      expect(c.places, hasLength(3));
      expect(c.waiting, hasLength(2));
      expect(c.issue('i')!.note, 'New pump');
      expect(c.issue('i')!.fix.single.bytes, _photo.bytes);
      expect(c.task('k')!.due.en, startsWith('Waits'));
      expect(c.canFinish(c.task('k')!), isFalse);

      b
        ..asked.clear()
        ..down = false;
      b.phone.happens('wake');
      await _settle();
      expect(c.waiting, isEmpty);
      expect(
        b.asked,
        containsAllInOrder([
          'PUT bucket',
          'POST /tasks/k/units/u1/evidence',
          'POST /tasks/k/units/u1/submit-test',
          'PUT bucket',
          'POST /qms/issues/i/submit',
        ]),
      );
      expect(b.phone.kept.keys.where((k) => k.startsWith('out:')), isEmpty);
      expect(b.phone.kept.keys.where((k) => k.startsWith('files:')), isEmpty);
    });

    test('a report is there at once', () async {
      final b = _amir();
      final c = await b.open();
      b.down = true;
      final i = await c.report(
        problem: Choices.problems[1],
        severity: Severity.high,
        shots: [_photo],
      );
      expect((i!.spot.en, i.holder), ('Tent 001', Role.cm));
      expect(i.photo.bytes, _photo.bytes);
      expect(c.isMine(i), isFalse);
    });

    test('what the backend refuses later waits for a decision', () async {
      final b = _campManager()..issue(_issue('in_progress'));
      final c = await b.open();
      b.down = true;
      await c.block('i', const T('Locked', 'Locked'));
      expect(c.issue('i')!.holder, Role.sup);
      b
        ..down = false
        ..refuse = 403;
      await c.refresh();
      expect(c.waiting.single.refused!.en, 'You cannot do this here.');
      expect(c.issue('i')!.holder, Role.cm, reason: 'as it stands there');
      b.refuse = null;
      await c.sendAgain(c.waiting.single);
      expect(c.waiting, isEmpty);
    });

    test('a step that arrived without an answer is not taken twice', () async {
      final b = _campManager()..issue(_issue('in_progress'));
      final c = await b.open();
      b.down = true;
      await c.sendFix('i', [_photo], '');
      b
        ..down = false
        ..refuseOnly = 'POST /qms/issues/i/submit'
        ..issue(_issue('resolved', log: [_log('submitted', 'manager')]));
      await c.refresh();
      expect(c.waiting, isEmpty);
    });
  });

  test('work goes back with a word, and says so to who did it', () async {
    final b = _campManager()
      ..task(_task('ready_to_test', 'amir', total: 2), [
        _unit(1, 'ready_to_test'),
        _unit(2, 'ready_to_test'),
      ]);
    final c = await b.open();
    await c.openTask('k');
    final t = c.task('k')!;
    expect(c.toCheck(t).map((p) => p.id), ['u1', 'u2']);
    expect(await c.returnTask('k', ' '), isFalse);
    expect(await c.returnTask('k', 'Too dark', places: {'u2'}), isTrue);
    expect(b.bodies['POST /tasks/k/units/u2/return'], {'note': 'Too dark'});
    expect(b.asked, isNot(contains('POST /tasks/k/units/u1/return')));

    final mine = _amir()
      ..task(_task('in_progress', 'me'), [
        {..._unit(1, 'in_progress'), 'return_note': 'Too dark'},
      ]);
    final a = await mine.open();
    await a.openTask('k');
    expect(a.task('k')!.back, 'Too dark');
  });

  test('a phone is named once the person allows it', () async {
    final b = _amir();
    b.phone
      ..notifyState = NotifyState.ask
      ..language = 'tr-TR';
    b.answers['GET /push/key'] = {'key': 'k'};
    final c = await b.open();
    await _settle();
    expect(b.asked, isNot(contains('GET /push/key')));
    await c.setNotifies(true);
    expect(c.notifies, isTrue);
    final id = b.phone.kept['device']!.json;
    expect(b.bodies['PUT /me/devices/$id'], {
      'endpoint': 'https://push/k',
      'p256dh': 'p',
      'auth': 'a',
      'language': 'tr-TR',
    });
    await c.setNotifies(false);
    expect(c.notifies, isFalse);
    expect(b.asked, contains('DELETE /me/devices/$id'));
  });

  group('Trouble', () {
    test('without a connection nothing opens, then a retry helps', () async {
      final b = _campManager()..down = true;
      final c = await b.open();
      expect(c.load, LoadState.failed);
      b.down = false;
      await c.refresh();
      expect(c.load, LoadState.ready);
    });

    test('a lost connection keeps what is there and says so', () async {
      final b = _campManager()..issue(_issue('open'));
      final c = await b.open();
      b.down = true;
      await c.refresh();
      expect(c.isStale, isTrue);
      expect(c.issues(), hasLength(1));
      expect(await c.takeIssue('i'), isTrue);
      expect(c.issue('i')!.status, IssueStatus.working);
      expect(c.issue('i')!.left.en, startsWith('Waits'));
      b.down = false;
      await c.refresh();
      expect(b.asked, contains('POST /qms/issues/i/start'));
      expect(c.waiting, isEmpty);
    });

    test('a step somebody else took first shows how it stands', () async {
      final b = _campManager()..issue(_issue('open'));
      final c = await b.open();
      b
        ..refuse = 409
        ..issue(_issue('in_progress'));
      await expectLater(c.takeIssue('i'), throwsA(isA<FieldFailure>()));
      expect(c.issue('i')!.status, IssueStatus.working);
    });
  });

  test('a file is what its first bytes say', () {
    String of(List<int> b, {bool video = false}) =>
        FieldApi.contentTypeOf(Uint8List.fromList(b), video: video);
    final mov = [0, 0, 0, 20, ...'ftypqt  '.codeUnits];
    expect(of([0x89, ...'PNG'.codeUnits]), 'image/png');
    expect(
      of([...'RIFF'.codeUnits, 0, 0, 0, 0, ...'WEBP'.codeUnits]),
      'image/webp',
    );
    expect(of([0, 0, 0, 24, ...'ftypheic'.codeUnits]), 'image/heic');
    expect(of(const []), 'image/jpeg');
    expect(of([0x1A, 0x45, 0xDF, 0xA3], video: true), 'video/webm');
    expect(of(mov, video: true), 'video/quicktime');
    expect(
      of([0, 0, 0, 24, ...'ftypisom'.codeUnits], video: true),
      'video/mp4',
    );
  });
}
