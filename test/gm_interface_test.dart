import 'package:flutter_test/flutter_test.dart';
import 'package:hajj_cc_mobile/app.dart';
import 'package:material_ui/material_ui.dart';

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
            data: MediaQueryData(disableAnimations: true),
            child: HajjMobileApp(useMockGm: true),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Command Dashboard
        expect(find.text('Faisal Al-Harbi'), findsWidgets);
        expect(find.text('83'), findsOneWidget);
        expect(find.text('Camp completion'), findsOneWidget);
        expect(find.text('Egypt'), findsWidgets);
        expect(find.text('Iraq'), findsWidgets);
        expect(find.text('Türkiye'), findsWidgets);
        expect(find.text('Needs attention'), findsOneWidget);

        // 2. Open Read-Only GPM Announcements from Bell icon
        await tester.tap(find.byKey(const Key('gm_announcements_bell')).first);
        await tester.pumpAndSettle();
        expect(find.text('GPM Announcements'), findsOneWidget);
        expect(
          find.text('Read-only · Only GPM can publish announcements'),
          findsOneWidget,
        );
        // Close sheet
        await tester.tapAt(const Offset(20, 40));
        await tester.pumpAndSettle();

        // 3. Navigate to Tasks tab & open task detail -> complete with photo evidence
        await tester.tap(find.byKey(const Key('gm_nav_1')));
        await tester.pumpAndSettle();
        expect(find.text('Weekly sector compliance report'), findsOneWidget);
        expect(find.text('Sector mattress count sign-off'), findsOneWidget);

        await tester.tap(find.text('Weekly sector compliance report'));
        await tester.pumpAndSettle();
        expect(find.text('Abdullah Al-Qahtani (GPM)'), findsWidgets);

        final completeBtn = find.byKey(const Key('task_complete_photo_button'));
        await tester.scrollUntilVisible(completeBtn, 200);
        await tester.ensureVisible(completeBtn);
        await tester.pumpAndSettle();
        await tester.tap(completeBtn);
        await tester.pumpAndSettle();

        // Evidence capture screen
        expect(find.text('Photo required to finish'), findsOneWidget);
        await tester.tap(find.byKey(const Key('evidence_shutter_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('evidence_submit_button')));
        await tester.pumpAndSettle();

        // Task now pending approval (requiresApproval == true)
        final pendingFinder = find.text('Pending Camp Manager / GPM approval');
        await tester.scrollUntilVisible(pendingFinder, 200);
        expect(pendingFinder, findsWidgets);

        // Back to Tasks tab
        Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
        await tester.pumpAndSettle();

        // 4. Navigate to Issues tab & escalate an issue to GPM with reason
        await tester.tap(find.byKey(const Key('gm_nav_2')));
        await tester.pumpAndSettle();
        expect(find.text('HVAC failure · Tent row B-22'), findsWidgets);

        await tester.tap(find.text('HVAC failure · Tent row B-22').last);
        await tester.pumpAndSettle();
        final escalateBtn = find.byKey(const Key('issue_send_to_gpm_button'));
        await tester.scrollUntilVisible(
          escalateBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(escalateBtn);
        await tester.pumpAndSettle();
        await tester.tap(escalateBtn);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('issue_escalate_reason_field')),
          'Compressor replacement requires GPM emergency vendor dispatch.',
        );
        await tester.tap(find.byKey(const Key('issue_confirm_escalate_button')));
        await tester.pumpAndSettle();
        final sentFinder = find.text('Sent to GPM');
        await tester.scrollUntilVisible(
          sentFinder,
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(sentFinder, findsOneWidget);

        Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
        await tester.pumpAndSettle();

        // 5. Navigate to Team tab & inspect Hassan Al-Ghamdi
        await tester.tap(find.byKey(const Key('gm_nav_3')));
        await tester.pumpAndSettle();
        expect(find.text('14 people · Arafat sector'), findsOneWidget);
        expect(find.text('Abdullah Al-Qahtani'), findsOneWidget);

        await tester.tap(find.text('Hassan Al-Ghamdi'));
        await tester.pumpAndSettle();
        expect(find.text('Track progress'), findsOneWidget);
        expect(find.text('64%'), findsOneWidget);
        expect(find.text('88%'), findsOneWidget);
        expect(find.text('71%'), findsOneWidget);

        Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
        await tester.pumpAndSettle();

        // 6. Navigate to Settings tab & switch language to Arabic (RTL)
        await tester.tap(find.byKey(const Key('gm_nav_4')));
        await tester.pumpAndSettle();
        expect(find.text('LANGUAGE'), findsOneWidget);
        expect(find.text('NOTIFICATIONS'), findsOneWidget);

        await tester.tap(find.text('العربية'));
        await tester.pumpAndSettle();
        expect(find.text('الإعدادات'), findsWidgets);
        expect(find.text('اللغة'), findsOneWidget);

        // 7. Sign out returns to LoginPage, and mock sign-in returns to GM Command
        final signOutBtn = find.byKey(const Key('gm_sign_out_button'));
        await tester.scrollUntilVisible(signOutBtn, 200);
        await tester.ensureVisible(signOutBtn);
        await tester.pumpAndSettle();
        await tester.tap(signOutBtn);
        await tester.pumpAndSettle();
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
        await tester.pumpAndSettle();
        expect(find.text('Faisal Al-Harbi'), findsWidgets);
      },
    );
  });
}
