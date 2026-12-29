import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hajj_cc_mobile/features/field/data/mock_data.dart';
import 'package:hajj_cc_mobile/features/field/models/field_models.dart';
import 'package:hajj_cc_mobile/features/field/models/permissions.dart';
import 'package:hajj_cc_mobile/features/field/state/field_controller.dart';

final _photo = Shot.photo(Uint8List(0));
const _reason = T('No spare part', 'لا توجد قطعة');

void main() {
  group('Fixing an issue', () {
    test('is taken, then sent for approval with a photo', () {
      final c = FieldController(role: Role.cm);
      final before = c.myIssueCount;
      expect(c.sendFix('ac', [_photo], ''), isFalse, reason: 'not taken yet');
      c.takeIssue('ac');
      expect(c.issue('ac')!.status, IssueStatus.working);
      expect(c.sendFix('ac', const [], ''), isFalse);
      expect(c.sendFix('ac', const [Shot.video()], ''), isFalse);
      expect(c.sendFix('ac', [_photo, const Shot.video()], ' ok '), isTrue);
      expect(c.issue('ac')!.status, IssueStatus.inReview);
      expect(c.issue('ac')!.note, 'ok');
      expect(c.canAct(c.issue('ac')!), isFalse);
      expect(c.myIssueCount, before - 1);
    });

    test('needs the manage permission', () {
      final c = FieldController(
        role: Role.cm,
        permissions: const [Permission.qmsIssueReadSubtree],
      );
      c.takeIssue('ac');
      expect(c.issue('ac')!.status, IssueStatus.open);
      expect(c.block('ac', _reason), isFalse);
    });
  });

  group('A blocked issue', () {
    test('goes from the Camp Manager to the Supervisor, with a reason', () {
      final c = FieldController(role: Role.cm);
      expect(c.block('leak', const T(' ', ' ')), isFalse);
      expect(c.block('leak', _reason), isTrue);
      expect(c.issue('leak')!.holder, Role.sup);
      expect(c.issue('leak')!.blocks.last.role, Role.cm);
      expect(c.block('leak', _reason), isFalse, reason: 'already handed on');
    });

    test('goes from the Supervisor to the GM and from the GM to the GPM', () {
      final sup = FieldController(role: Role.sup);
      expect(sup.block('board', _reason), isTrue);
      expect(sup.issue('board')!.holder, Role.gm);

      final gm = FieldController(role: Role.gm);
      expect(gm.block('pump', _reason), isTrue);
      expect(gm.issue('pump')!.holder, isNull);
      expect(gm.isMine(gm.issue('pump')!), isFalse);
    });
  });

  group('Amir', () {
    test('sees only own reports and tasks', () {
      final c = FieldController(role: Role.amir);
      expect(c.issues().map((i) => i.reporter).toSet(), {'amir'});
      expect(c.tasks().map((t) => t.assignee).toSet(), {'amir'});
      expect(c.team, isEmpty);
    });

    test('reports an issue to the Camp Manager, photo needed', () {
      final c = FieldController(role: Role.amir);
      final water = MockData.problems[1];
      Issue? send(List<Shot> shots) =>
          c.report(problem: water, severity: Severity.critical, shots: shots);
      expect(send(const []), isNull);
      expect(send(const [Shot.video()]), isNull);
      final issue = send([_photo])!;
      expect(issue.holder, Role.cm);
      expect(c.issues().first.id, issue.id);
      // Can be pushed once, never fixed, by the Amir.
      expect(c.canAct(issue), isFalse);
      expect(c.block(issue.id, _reason), isTrue);
      expect(c.canSendUp(c.issue(issue.id)!), isFalse);
    });
  });

  group('Tasks', () {
    test('finish only when every item is ticked and a photo is there', () {
      final c = FieldController(role: Role.cm);
      expect(c.finishTask('power', [_photo]), isFalse);
      final open = c.task('power')!.checklist.indexWhere((x) => !x.done);
      c.toggleCheck('power', open);
      expect(c.task('power')!.progress, 100);
      expect(c.finishTask('power', const []), isFalse);
      expect(c.finishTask('power', [_photo]), isTrue);
      expect(c.task('power')!.status, TaskStatus.toCheck);
      expect(c.verifyTask('power'), isFalse, reason: 'own work');
    });

    test('are checked by the one above, not ticked for others', () {
      final c = FieldController(role: Role.cm);
      c.toggleCheck('fire', 0);
      expect(c.task('fire')!.checklist.first.done, isFalse);
      expect(c.verifyTask('wash'), isTrue);
      expect(c.task('wash')!.status, TaskStatus.done);
    });
  });

  test('only the GM publishes announcements', () {
    for (final role in Role.values) {
      final c = FieldController(role: role);
      final count = c.news.length;
      expect(
        c.publish(title: 'Hi', body: '', urgent: false),
        role == Role.gm,
        reason: role.name,
      );
      expect(c.news.length, count + (role == Role.gm ? 1 : 0));
    }
    expect(
      FieldController(role: Role.gm)
          .publish(title: ' ', body: '', urgent: true),
      isFalse,
    );
  });

  test('a chosen place narrows the lists, not the totals', () {
    final c = FieldController(role: Role.cm);
    final all = c.issues().length;
    c.selectPlace(c.places.first.id);
    expect(c.issues(filtered: true).length, lessThan(all));
    expect(c.issues().length, all);
  });

  test('sample data holds together', () {
    for (final i in MockData.issues) {
      expect(FieldController.personById(i.reporter), isNotNull, reason: i.id);
    }
    for (final t in MockData.tasks) {
      expect(FieldController.personById(t.assignee), isNotNull, reason: t.id);
      expect(
        t.checker == 'gpm' || FieldController.personById(t.checker) != null,
        isTrue,
        reason: t.id,
      );
    }
  });
}
