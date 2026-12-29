import 'package:flutter_test/flutter_test.dart';
import 'package:hajj_cc_mobile/app.dart';
import 'package:material_ui/material_ui.dart';

/// The shell runs looping background animations, so pumpAndSettle never
/// settles; advance the clock in fixed steps instead.
Future<void> _advance(WidgetTester tester, [int steps = 15]) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void _pop(WidgetTester tester) {
  Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
}

void main() {
  group('GM Mobile Interface (Mock Mode)', () {
    testWidgets(
      'renders Command dashboard, navigates all 5 tabs, and enforces GM workflows',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MediaQuery(
            // A real size: bottom sheets size themselves from MediaQuery.
            data: MediaQueryData(size: Size(430, 932), disableAnimations: true),
            child: HajjMobileApp(useMockGm: true),
          ),
        );
        await _advance(tester);

        // 1. Command Dashboard
        expect(find.text('Faisal Al-Harbi'), findsWidgets);
        expect(find.text('83'), findsOneWidget);
        expect(find.text('Camp completion'), findsOneWidget);
        expect(find.text('Egypt'), findsWidgets);
        expect(find.text('Iraq'), findsWidgets);
        expect(find.text('Türkiye'), findsWidgets);
        expect(find.text('Needs attention'), findsOneWidget);

        // 2. Announcements: a Sector GM may publish to the sector
        // (announcement.publish in the backend defaults).
        await tester.tap(find.byKey(const Key('gm_announcements_bell')).first);
        await _advance(tester);
        expect(find.text('Announcements'), findsOneWidget);
        expect(find.text('You can publish to the Arafat sector'), findsOneWidget);
        await tester.tap(find.byKey(const Key('announcement_compose_button')));
        await _advance(tester);
        await tester.enterText(
          find.byKey(const Key('announcement_title_field')),
          'Shift change at 18:00',
        );
        await tester.enterText(
          find.byKey(const Key('announcement_body_field')),
          'All camp managers report at the sector office.',
        );
        await tester.pump();
        await tester.tap(find.byKey(const Key('announcement_publish_button')));
        await _advance(tester);
        expect(find.byKey(const Key('announcement_publish_button')), findsNothing);
        expect(find.text('Shift change at 18:00'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded).last);
        await _advance(tester);
        expect(find.text('Announcements'), findsNothing);

        // 3. Tasks: own task can be submitted for test with a photo; no
        // Split & Assign (only GPM assigns tasks).
        await tester.tap(find.byKey(const Key('gm_nav_1')));
        await _advance(tester);
        expect(find.text('Weekly sector compliance report'), findsOneWidget);
        expect(find.text('Sector mattress count sign-off'), findsOneWidget);

        await tester.tap(find.text('Weekly sector compliance report'));
        await _advance(tester);
        expect(find.text('Abdullah Al-Qahtani (GPM)'), findsWidgets);
        expect(find.byKey(const Key('task_split_assign_button')), findsNothing);

        final completeBtn = find.byKey(const Key('task_complete_photo_button'));
        await tester.scrollUntilVisible(completeBtn, 200);
        await _advance(tester, 3);
        await tester.tap(completeBtn);
        await _advance(tester);

        // Evidence capture screen
        expect(find.text('Photo required to finish'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded));
        await _advance(tester);
        _pop(tester);
        await _advance(tester);

        // 4. Issues: acknowledge, then send up to the GPM with a reason.
        await tester.tap(find.byKey(const Key('gm_nav_2')));
        await _advance(tester);
        expect(find.text('Power outage · Tent block C-14'), findsWidgets);

        await tester.tap(find.text('Power outage · Tent block C-14').last);
        await _advance(tester);
        final ackBtn = find.byKey(const Key('issue_acknowledge_button'));
        await tester.scrollUntilVisible(
          ackBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(ackBtn);
        await _advance(tester);
        expect(
          find.byKey(const Key('issue_send_fix_button')),
          findsOneWidget,
        );

        final escalateBtn = find.byKey(const Key('issue_send_to_gpm_button'));
        await tester.scrollUntilVisible(
          escalateBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(escalateBtn);
        await _advance(tester);
        await tester.enterText(
          find.byKey(const Key('issue_escalate_reason_field')),
          'Feeder replacement requires GPM emergency vendor dispatch.',
        );
        await tester.tap(find.byKey(const Key('issue_confirm_escalate_button')));
        await _advance(tester);
        final sentFinder = find.text('Blocked · with GPM');
        await tester.scrollUntilVisible(
          sentFinder,
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(sentFinder, findsOneWidget);
        _pop(tester);
        await _advance(tester);

        // 5. Team: Iraq's people are the Supervisor's team; no Assign action.
        await tester.tap(find.byKey(const Key('gm_nav_3')));
        await _advance(tester);
        expect(find.text('18 people · Arafat sector'), findsOneWidget);
        expect(find.text('Abdullah Al-Qahtani'), findsOneWidget);

        await tester.tap(find.text('Hassan Al-Ghamdi'));
        await _advance(tester);
        expect(find.text('Track progress'), findsOneWidget);
        expect(find.text('64%'), findsOneWidget);
        expect(find.text('88%'), findsOneWidget);
        expect(find.text('71%'), findsOneWidget);
        expect(find.text('Assign'), findsNothing);
        _pop(tester);
        await _advance(tester);

        // 6. Settings: switch language to Arabic (RTL)
        await tester.tap(find.byKey(const Key('gm_nav_4')));
        await _advance(tester);
        expect(find.text('LANGUAGE'), findsOneWidget);
        expect(find.text('NOTIFICATIONS'), findsOneWidget);

        await tester.tap(find.text('العربية'));
        await _advance(tester);
        expect(find.text('الإعدادات'), findsWidgets);
        expect(find.text('اللغة'), findsOneWidget);

        // 7. Sign out returns to LoginPage, and mock sign-in returns to GM
        final signOutBtn = find.byKey(const Key('gm_sign_out_button'));
        await tester.scrollUntilVisible(signOutBtn, 200);
        await _advance(tester, 3);
        await tester.tap(signOutBtn);
        await _advance(tester);
        expect(find.byKey(const Key('login_submit_button')), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('login_identifier_field')),
          'faisal.alharbi@emaar.sa',
        );
        await tester.enterText(
          find.byKey(const Key('login_password_field')),
          'MockPass123!',
        );
        final loginBtn = find.byKey(const Key('login_submit_button'));
        await tester.ensureVisible(loginBtn);
        await tester.tap(loginBtn);
        await _advance(tester);
        // Still in Arabic from step 6.
        expect(find.text('فيصل الحربي'), findsWidgets);
      },
    );
  });
}
