import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hajj_cc_mobile/features/field/data/choices.dart';
import 'package:hajj_cc_mobile/features/field/data/mock_data.dart';
import 'package:hajj_cc_mobile/features/field/models/field_models.dart';
import 'package:hajj_cc_mobile/features/field/models/permissions.dart';
import 'package:hajj_cc_mobile/features/field/state/field_controller.dart';
import 'package:hajj_cc_mobile/features/field/state/sample_field_controller.dart';

final _photo = Shot.photo(Uint8List(0));
const _reason = T('No spare part', 'لا توجد قطعة');

void main() {
  group('Fixing an issue', () {
    test('is taken, then sent for approval with a photo', () async {
      final c = FieldController(role: Role.cm);
      final before = c.myIssueCount;
      expect(
        await c.sendFix('ac', [_photo], ''),
        isFalse,
        reason: 'not taken yet',
      );
      await c.takeIssue('ac');
      expect(c.issue('ac')!.status, IssueStatus.working);
      expect(await c.sendFix('ac', const [], ''), isFalse);
      expect(await c.sendFix('ac', const [Shot.video()], ''), isFalse);
      expect(
        await c.sendFix('ac', [_photo, const Shot.video()], ' ok '),
        isTrue,
      );
      expect(c.issue('ac')!.status, IssueStatus.inReview);
      expect(c.issue('ac')!.note, 'ok');
      expect(c.canAct(c.issue('ac')!), isFalse);
      expect(c.myIssueCount, before - 1);
    });

    test('needs the manage permission', () async {
      final c = FieldController(
        role: Role.cm,
        permissions: const [Permission.qmsIssueReadSubtree],
      );
      await c.takeIssue('ac');
      expect(c.issue('ac')!.status, IssueStatus.open);
      expect(await c.block('ac', _reason), isFalse);
    });
  });

  group('A blocked issue', () {
    test(
      'goes from the Camp Manager to the Supervisor, with a reason',
      () async {
        final c = FieldController(role: Role.cm);
        expect(await c.block('leak', const T(' ', ' ')), isFalse);
        expect(await c.block('leak', _reason), isTrue);
        expect(c.issue('leak')!.holder, Role.sup);
        expect(c.issue('leak')!.blocks.last.role, Role.cm);
        expect(
          await c.block('leak', _reason),
          isFalse,
          reason: 'already handed on',
        );
      },
    );

    test(
      'goes from the Supervisor to the GM and from the GM to the GPM',
      () async {
        final sup = FieldController(role: Role.sup);
        expect(await sup.block('board', _reason), isTrue);
        expect(sup.issue('board')!.holder, Role.gm);

        final gm = FieldController(role: Role.gm);
        expect(await gm.block('pump', _reason), isTrue);
        expect(gm.issue('pump')!.holder, isNull);
        expect(gm.isMine(gm.issue('pump')!), isFalse);
      },
    );
  });

  group('Amir', () {
    test('sees only own reports and tasks', () async {
      final c = FieldController(role: Role.amir);
      expect(c.issues().map((i) => i.reporter).toSet(), {'amir'});
      expect(c.tasks().map((t) => t.assignee).toSet(), {'amir'});
      expect(c.team, isEmpty);
    });

    test('reports an issue to the Camp Manager, photo needed', () async {
      final c = FieldController(role: Role.amir);
      final water = Choices.problems[1];
      Future<Issue?> send(List<Shot> shots) =>
          c.report(problem: water, severity: Severity.critical, shots: shots);
      expect(await send(const []), isNull);
      expect(await send(const [Shot.video()]), isNull);
      final issue = (await send([_photo]))!;
      expect(issue.holder, Role.cm);
      expect(c.issues().first.id, issue.id);
      // Can be pushed once, never fixed, by the Amir.
      expect(c.canAct(issue), isFalse);
      expect(await c.block(issue.id, _reason), isTrue);
      expect(c.canSendUp(c.issue(issue.id)!), isFalse);
    });
  });

  group('Tasks', () {
    test(
      'finish only when every item is ticked and a photo is there',
      () async {
        final c = FieldController(role: Role.cm);
        expect(await c.finishTask('power', [_photo]), isFalse);
        final open = c.task('power')!.checklist.indexWhere((x) => !x.done);
        await c.toggleCheck('power', open);
        expect(c.task('power')!.progress, 100);
        expect(await c.finishTask('power', const []), isFalse);
        expect(await c.finishTask('power', [_photo]), isTrue);
        expect(c.task('power')!.status, TaskStatus.toCheck);
        expect(await c.verifyTask('power'), isFalse, reason: 'own work');
      },
    );

    test('are checked by the one above, not ticked for others', () async {
      final c = FieldController(role: Role.cm);
      await c.toggleCheck('fire', 0);
      expect(c.task('fire')!.checklist.first.done, isFalse);
      expect(await c.verifyTask('wash'), isTrue);
      expect(c.task('wash')!.status, TaskStatus.done);
    });
  });

  test('only the GM publishes announcements', () async {
    for (final role in Role.values) {
      final c = FieldController(role: role);
      final count = c.news.length;
      expect(
        await c.publish(title: 'Hi', body: '', urgent: false),
        role == Role.gm,
        reason: role.name,
      );
      expect(c.news.length, count + (role == Role.gm ? 1 : 0));
    }
    expect(
      await FieldController(role: Role.gm)
          .publish(title: ' ', body: '', urgent: true),
      isFalse,
    );
  });

  test('a chosen place narrows the lists, not the totals', () async {
    final c = FieldController(role: Role.cm);
    final all = c.issues().length;
    c.selectPlace(c.places.first.id);
    expect(c.issues(filtered: true).length, lessThan(all));
    expect(c.issues().length, all);
  });

  test('sample data holds together', () async {
    for (final i in MockData.issues) {
      expect(
        SampleFieldController.personById(i.reporter),
        isNotNull,
        reason: i.id,
      );
    }
    for (final t in MockData.tasks) {
      expect(
        SampleFieldController.personById(t.assignee),
        isNotNull,
        reason: t.id,
      );
      expect(
        t.checker == 'gpm' ||
            SampleFieldController.personById(t.checker) != null,
        isTrue,
        reason: t.id,
      );
    }
  });
}
