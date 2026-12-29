import 'package:flutter_test/flutter_test.dart';
import 'package:hajj_cc_mobile/app.dart';
import 'package:hajj_cc_mobile/core/i18n/app_locale.dart';
import 'package:hajj_cc_mobile/features/amir/data/amir_mock_data.dart';
import 'package:hajj_cc_mobile/features/amir/presentation/amir_report_issue_page.dart';
import 'package:hajj_cc_mobile/features/auth/state/auth_controller.dart';
import 'package:hajj_cc_mobile/features/camp_manager/data/camp_manager_mock_data.dart';
import 'package:hajj_cc_mobile/features/gm/models/gm_models.dart';
import 'package:hajj_cc_mobile/features/gm/presentation/pages/gm_send_fix_page.dart';
import 'package:hajj_cc_mobile/features/gm/state/gm_controller.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

/// The shells run looping background animations, so pumpAndSettle never
/// settles; advance the clock in fixed steps instead.
Future<void> _advance(WidgetTester tester, [int steps = 15]) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void _phoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _pumpApp(WidgetTester tester, MockDemoRole role) async {
  _phoneSize(tester);
  await tester.pumpWidget(
    MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: HajjMobileApp(useMockGm: true, initialMockRole: role),
    ),
  );
  await _advance(tester);
}

GmEvidence _fakePhoto(String location) => GmEvidence(
  id: 'ev-test',
  capturedAt: DateTime(2026, 6, 1, 9),
  locationLabel: location,
  coordinates: '21.35° N, 39.98° E',
  source: 'camera',
);

void main() {
  group('Camp Manager and Amir mock data', () {
    test('demo login picks the account from the identifier', () {
      expect(
        MockGmAuthController.roleForIdentifier('ibrahim.kaya@emaar.sa'),
        MockDemoRole.campManager,
      );
      expect(
        MockGmAuthController.roleForIdentifier('khaled.nasser@emaar.sa'),
        MockDemoRole.amir,
      );
      expect(MockGmAuthController.roleForIdentifier('Amir'), MockDemoRole.amir);
    });

    test('Camp Manager data is one camp with block-tagged issues', () {
      final s = CampManagerMockData.scenario;
      final tasks = s.tasks();
      final issues = s.issues();
      final team = s.team();
      final ids = <String>{};
      for (final id in [
        ...tasks.map((t) => t.id),
        ...issues.map((i) => i.id),
        ...team.map((m) => m.id),
      ]) {
        expect(ids.add(id), isTrue, reason: 'duplicate id $id');
      }
      expect(tasks.where((t) => t.assignedToMe).length, 3);
      expect(tasks.where((t) => !t.assignedToMe).length, 5);
      expect(issues.where((i) => i.assignedToMe).length, 5);
      expect(issues.where((i) => !i.assignedToMe).length, 3);
      expect(team.length, 4);
      expect(team.every((m) => m.role == GmTeamRole.amir), isTrue);
      for (final t in tasks) {
        expect(t.campName, CampManagerMockData.campName, reason: t.id);
        expect(t.assignedByName, contains('(GPM)'), reason: t.id);
        if (!t.assignedToMe) {
          final m = team.firstWhere((m) => m.id == t.assigneeId);
          expect(m.name, t.assigneeName, reason: t.id);
        }
      }
      final blocks = s.blockCompletions.map((b) => b.$1).toSet();
      for (final i in issues) {
        expect(i.campName, CampManagerMockData.campName, reason: i.id);
        expect(blocks, contains(i.blockName), reason: i.id);
        expect(
          team.any((m) => m.name == i.reporterName),
          isTrue,
          reason: '${i.id}: reporter is a block Amir',
        );
      }
    });

    test('the Amir sees the same tasks and reports as their Camp Manager', () {
      final cm = GmController(scenario: CampManagerMockData.scenario);
      final amir = GmController(scenario: AmirMockData.scenario);
      final khaled = cm.memberById(AmirMockData.selfId)!;
      expect(khaled.name, AmirMockData.amirName);
      expect(
        amir.tasks.map((t) => t.id),
        cm.tasksForMember(AmirMockData.selfId).map((t) => t.id),
      );
      expect(amir.tasks.every((t) => t.assignedToMe), isTrue);
      expect(amir.issues.every(amir.reportedByMe), isTrue);
      expect(amir.issues.length, cm.openIssuesFor(khaled));
    });
  });

  group('Camp Manager and Amir actions', () {
    test('Camp Manager verifies Amir work and manages camp issues', () {
      final c = GmController(scenario: CampManagerMockData.scenario);
      final rtt = c.taskById('cm-task-t3')!;
      expect(c.canVerify(rtt), isTrue);
      c.verifyTask(rtt.id);
      expect(c.taskById(rtt.id)!.status, GmTaskStatus.done);

      expect(c.canManageIssues, isTrue);
      c.escalateIssue(issueId: 'cm-iss-2', reason: 'Needs region plumber');
      expect(c.issueById('cm-iss-2')!.escalatedTo, 'Supervisor');
    });

    test('Amir submits only with a full checklist and cannot verify', () {
      final c = GmController(scenario: AmirMockData.scenario);
      final task = c.taskById('cm-task-t2')!;
      expect(c.canVerifyTasks, isFalse);
      expect(c.canManageIssues, isFalse);
      expect(c.checklistBlocksSubmit(task), isTrue);
      expect(c.canSubmitForTest(task), isFalse);
      for (final item in task.checklist) {
        c.toggleChecklistItem(task.id, item.id);
      }
      final ticked = c.taskById(task.id)!;
      expect(c.checklistBlocksSubmit(ticked), isFalse);
      expect(c.canSubmitForTest(ticked), isTrue);
      c.submitTaskForTest(
        taskId: task.id,
        evidence: _fakePhoto('Camp 3 · Block C'),
      );
      expect(c.taskById(task.id)!.status, GmTaskStatus.readyToTest);
    });

    test('Amir reports an issue with a photo and sends it up', () {
      final c = GmController(scenario: AmirMockData.scenario);
      final before = c.issues.length;
      final issue = c.reportIssue(
        title: 'Tent pole cracked · C-03',
        description: 'Main pole cracked at the base.',
        severity: GmIssueSeverity.high,
        areaName: 'Tent C-03',
        evidence: _fakePhoto('Camp 3 · Tent C-03'),
      )!;
      expect(c.issues.length, before + 1);
      expect(issue.blockName, 'Block C');
      expect(issue.campName, 'Camp 3');
      expect(issue.evidences, hasLength(1));
      expect(c.reportedByMe(issue), isTrue);
      expect(c.canEscalate(issue), isTrue);
      // Not their report: no escalation without qms.issue.manage.
      final other = GmIssue(
        id: 'x',
        title: 'x',
        titleAr: 'x',
        severity: GmIssueSeverity.low,
        status: GmIssueStatus.open,
        assignedToMe: false,
        region: GmRegion.iraq,
        campName: 'Camp 3',
        areaName: 'x',
        description: '',
        descriptionAr: '',
        contractorName: '',
        contractorCompany: '',
        contractorPhone: '',
        reporterName: 'Someone else',
        reporterRole: '',
        reporterPhone: '',
        reportedAtLabel: '',
        photoLabels: const [],
      );
      expect(c.canEscalate(other), isFalse);

      c.escalateIssue(issueId: issue.id, reason: 'Unsafe, tent must close');
      final sent = c.issueById(issue.id)!;
      expect(sent.escalatedTo, 'Camp Manager');
      expect(c.canEscalate(sent), isFalse);
    });
  });

  group('Camp Manager screen', () {
    testWidgets('Command shows blocks; Issues filter by block', (tester) async {
      await _pumpApp(tester, MockDemoRole.campManager);

      expect(find.text('Ibrahim Kaya'), findsOneWidget);
      expect(find.text('Camp Manager · Camp 3'), findsOneWidget);
      expect(find.text('Block completion'), findsOneWidget);
      expect(find.text('4 blocks'), findsOneWidget);
      for (final b in ['Block A', 'Block B', 'Block C', 'Block D']) {
        expect(find.byKey(Key('command_block_$b')), findsOneWidget);
      }
      expect(find.text('Camp completion'), findsNothing);

      await tester.tap(find.byKey(const Key('gm_nav_2')));
      await _advance(tester);
      expect(find.text('In my camp · 7 open'), findsOneWidget);
      expect(find.byKey(const Key('issues_block_filter')), findsOneWidget);
      expect(find.byKey(const Key('issues_camp_filter')), findsNothing);
      expect(find.text('All blocks'), findsOneWidget);
      expect(find.text('HVAC failure · Tent row B-22'), findsOneWidget);

      final blockD = find.byKey(const Key('issues_block_Block D'));
      await tester.ensureVisible(blockD);
      await _advance(tester, 3);
      await tester.tap(blockD);
      await _advance(tester, 5);
      expect(find.text('Power board overheating · Block D'), findsOneWidget);
      expect(find.text('HVAC failure · Tent row B-22'), findsNothing);

      // Team: the camp's Amirs; reports to the Supervisor.
      await tester.tap(find.byKey(const Key('gm_nav_3')));
      await _advance(tester);
      expect(find.text('4 people · Camp 3'), findsOneWidget);
      expect(find.text('Reports to · Supervisor'), findsOneWidget);
      expect(find.text('Camp Mgrs'), findsNothing);
      expect(find.text('Khaled Nasser'), findsOneWidget);
    });
  });

  group('sending a fix for approval', () {
    testWidgets('needs a photo; the video and the note are optional', (
      tester,
    ) async {
      _phoneSize(tester);
      final c = GmController(scenario: CampManagerMockData.scenario);
      bool? sent;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  sent = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => GmSendFixPage(
                        issueId: 'cm-iss-1',
                        controller: c,
                        localeController: LocaleController(),
                        captureEvidence: (_, location) async =>
                            _fakePhoto(location),
                        pickVideo: () async => XFile('fix.mp4'),
                      ),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await _advance(tester);
      final send = find.byKey(const Key('fix_send_button'));

      await tester.tap(find.byKey(const Key('fix_add_video')));
      await _advance(tester, 3);
      expect(find.text('Video added'), findsOneWidget);
      await tester.ensureVisible(send);
      await tester.tap(send);
      await _advance(tester, 3);
      expect(sent, isNull);
      expect(c.issueById('cm-iss-1')!.isInReview, isFalse);

      await tester.tap(find.byKey(const Key('fix_add_photo')));
      await _advance(tester, 3);
      await tester.ensureVisible(send);
      await tester.tap(send);
      await _advance(tester);
      expect(sent, isTrue);
      final issue = c.issueById('cm-iss-1')!;
      expect(issue.isInReview, isTrue);
      expect(issue.fixEvidences, hasLength(2));
    });
  });

  group('Amir screen', () {
    testWidgets('tasks, checklist gate, and sending a report up', (
      tester,
    ) async {
      await _pumpApp(tester, MockDemoRole.amir);

      expect(find.text('My tasks'), findsWidgets);
      expect(find.text('Camp 3 · Block C · 2 open'), findsOneWidget);
      expect(find.text('Block C fire extinguisher check'), findsOneWidget);
      expect(find.text('Block C morning tent round'), findsOneWidget);
      expect(find.byKey(const Key('gm_nav_3')), findsNothing);

      // A task with unticked checklist items cannot be submitted yet.
      await tester.tap(find.text('Block C fire extinguisher check'));
      await _advance(tester);
      final hint = find.byKey(const Key('task_finish_checklist_hint'));
      await tester.scrollUntilVisible(
        hint,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(hint, findsOneWidget);
      expect(find.byKey(const Key('task_complete_photo_button')), findsNothing);
      for (final item in [
        'Gauges in the green zone',
        'Seals and tags intact',
      ]) {
        await tester.ensureVisible(find.text(item));
        await tester.tap(find.text(item));
        await _advance(tester, 3);
      }
      expect(hint, findsNothing);
      final complete = find.byKey(const Key('task_complete_photo_button'));
      await tester.scrollUntilVisible(
        complete,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(complete, findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await _advance(tester);

      // Reports: own reports, send one up to the Camp Manager.
      await tester.tap(find.byKey(const Key('gm_nav_1')));
      await _advance(tester);
      expect(find.text('My reports'), findsOneWidget);
      expect(find.byKey(const Key('amir_report_issue_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('amir_report_cm-iss-2')));
      await _advance(tester);
      expect(find.byKey(const Key('issue_acknowledge_button')), findsNothing);
      final send = find.byKey(const Key('issue_send_to_gpm_button'));
      await tester.ensureVisible(send);
      await tester.tap(send);
      await _advance(tester, 5);
      await tester.enterText(
        find.byKey(const Key('issue_escalate_reason_field')),
        'Carpet soaked, pilgrims cannot sleep',
      );
      await tester.tap(find.byKey(const Key('issue_confirm_escalate_button')));
      await _advance(tester, 5);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await _advance(tester);
      expect(find.textContaining('Sent to Camp Manager'), findsOneWidget);
    });

    testWidgets('report form needs a title and a photo', (tester) async {
      _phoneSize(tester);
      final controller = GmController(scenario: AmirMockData.scenario);
      final locale = LocaleController();
      GmIssue? result;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<GmIssue>(
                    MaterialPageRoute(
                      builder: (_) => AmirReportIssuePage(
                        controller: controller,
                        localeController: locale,
                        captureEvidence: (_, location) async =>
                            _fakePhoto(location),
                      ),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await _advance(tester);
      expect(find.text('New report'), findsOneWidget);
      expect(find.text('Camp 3 · Block C'), findsWidgets);

      final submit = find.byKey(const Key('amir_report_submit_button'));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await _advance(tester, 3);
      expect(find.text('Required'), findsOneWidget);
      expect(find.text('Add an evidence photo first.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('amir_report_title_field')),
        'Water leak in tent C-07',
      );
      await tester.tap(find.byKey(const Key('amir_report_severity_high')));
      final photo = find.byKey(const Key('amir_report_photo_card'));
      await tester.ensureVisible(photo);
      await tester.tap(photo);
      await _advance(tester, 3);
      expect(find.text('Photo attached'), findsOneWidget);
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await _advance(tester);

      expect(result, isNotNull);
      expect(result!.severity, GmIssueSeverity.high);
      expect(result!.evidences, hasLength(1));
      expect(controller.issueById(result!.id), isNotNull);
    });
  });

  group('layout on small phones and in Arabic', () {
    for (final role in [MockDemoRole.campManager, MockDemoRole.amir]) {
      for (final ar in [false, true]) {
        testWidgets('${role.name} renders every tab at 360x640'
            '${ar ? ' in Arabic' : ''}', (tester) async {
          tester.view.physicalSize = const Size(360, 640);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final locale = LocaleController();
          if (ar) locale.setLocale(AppLocale.ar);
          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: HajjMobileApp(
                useMockGm: true,
                initialMockRole: role,
                localeController: locale,
              ),
            ),
          );
          await _advance(tester);
          final tabs = role == MockDemoRole.amir ? 3 : 5;
          for (var i = 0; i < tabs; i++) {
            await tester.tap(find.byKey(Key('gm_nav_$i')));
            await _advance(tester, 8);
            expect(tester.takeException(), isNull, reason: 'tab $i');
          }
          if (ar) {
            expect(
              find.byWidgetPredicate(
                (w) =>
                    w is Directionality && w.textDirection == TextDirection.rtl,
              ),
              findsWidgets,
            );
          }
          await _advance(tester);
        });
      }
    }

    testWidgets('Amir opens the report form from the shell and goes back', (
      tester,
    ) async {
      await _pumpApp(tester, MockDemoRole.amir);
      await tester.tap(find.byKey(const Key('gm_nav_1')));
      await _advance(tester);
      await tester.tap(find.byKey(const Key('amir_report_issue_button')));
      await _advance(tester);
      expect(find.text('New report'), findsOneWidget);
      expect(tester.takeException(), isNull);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await _advance(tester);
      expect(find.text('My reports'), findsOneWidget);
    });
  });
}
