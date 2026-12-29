import 'package:flutter_test/flutter_test.dart';
import 'package:hajj_cc_mobile/app.dart';
import 'package:hajj_cc_mobile/features/auth/state/auth_controller.dart';
import 'package:hajj_cc_mobile/features/supervisor/data/supervisor_mock_data.dart';
import 'package:material_ui/material_ui.dart';

/// The shell runs looping background animations, so pumpAndSettle never
/// settles; advance the clock in fixed steps instead.
Future<void> _advance(WidgetTester tester, [int steps = 15]) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pumpApp(WidgetTester tester, {MockDemoRole? role}) async {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: HajjMobileApp(useMockGm: true, initialMockRole: role),
    ),
  );
  await _advance(tester);
}

void main() {
  group('Region Supervisor mobile interface (mock mode)', () {
    test('demo login picks the account from the identifier', () {
      expect(
        MockGmAuthController.roleForIdentifier('omar.khalifa@emaar.sa'),
        MockDemoRole.regionSupervisor,
      );
      expect(
        MockGmAuthController.roleForIdentifier('Supervisor'),
        MockDemoRole.regionSupervisor,
      );
      expect(
        MockGmAuthController.roleForIdentifier('faisal.alharbi@emaar.sa'),
        MockDemoRole.sectorGm,
      );
    });

    test('mock data matches the design counts', () {
      final s = SupervisorMockData.scenario;
      final tasks = s.tasks();
      final issues = s.issues();
      expect(tasks.where((t) => t.assignedToMe).length, 3);
      expect(tasks.where((t) => !t.assignedToMe).length, 10);
      expect(issues.where((i) => i.assignedToMe).length, 4);
      expect(issues.where((i) => !i.assignedToMe).length, 6);
      expect(s.team().length, 8);
      expect(s.totalCamps, 4);
    });

    testWidgets(
      'Command, Tasks, Issues, Team and Settings are scoped to Iraq',
      (tester) async {
        await _pumpApp(tester, role: MockDemoRole.regionSupervisor);

        // Command
        expect(find.text('Omar Khalifa'), findsOneWidget);
        expect(find.text('Supervisor · Iraq'), findsOneWidget);
        expect(find.text('Camp completion'), findsOneWidget);
        expect(find.text('4 camps'), findsWidgets);
        // The single region starts expanded with its four camps.
        for (final camp in ['Camp 3', 'Camp 5', 'Camp 8', 'Camp 9']) {
          expect(find.text(camp), findsOneWidget);
        }
        expect(find.text('Egypt'), findsNothing);
        expect(find.text('View region'), findsNothing);

        // Tasks
        await tester.tap(find.byKey(const Key('gm_nav_1')));
        await _advance(tester);
        expect(find.text('Iraq region · 13 open'), findsOneWidget);
        expect(find.text('Assigned to me · 3'), findsOneWidget);
        expect(find.text('My team · 10'), findsOneWidget);
        expect(find.text('Weekly region compliance report'), findsOneWidget);

        // Issues: camp tabs instead of region tabs
        await tester.tap(find.byKey(const Key('gm_nav_2')));
        await _advance(tester);
        expect(find.text('In my region · 10 open'), findsOneWidget);
        expect(find.byKey(const Key('issues_camp_filter')), findsOneWidget);
        expect(find.text('All camps'), findsOneWidget);
        expect(find.text('All regions'), findsNothing);
        expect(find.text('HVAC failure · Tent row B-22'), findsOneWidget);
        await tester.tap(find.text('Camp 5').last);
        await _advance(tester, 5);
        expect(
          find.text('Fire exit blocked by storage crates'),
          findsOneWidget,
        );
        expect(find.text('HVAC failure · Tent row B-22'), findsNothing);

        // Team: reports to the GM, no Supervisors filter
        await tester.tap(find.byKey(const Key('gm_nav_3')));
        await _advance(tester);
        expect(find.text('8 people · Iraq region'), findsOneWidget);
        expect(find.text('Reports to · GM'), findsOneWidget);
        expect(find.text('Faisal Al-Harbi'), findsOneWidget);
        expect(find.text('Supervisors'), findsNothing);
        expect(find.text('Camp Mgrs'), findsOneWidget);

        // Settings
        await tester.tap(find.byKey(const Key('gm_nav_4')));
        await _advance(tester);
        expect(find.text('Omar Khalifa'), findsOneWidget);
        expect(find.text('Supervisor · Iraq'), findsOneWidget);
      },
    );

    testWidgets('signing out and picking the demo supervisor opens its shell', (
      tester,
    ) async {
      await _pumpApp(tester);
      expect(find.text('Faisal Al-Harbi'), findsWidgets);

      await tester.tap(find.byKey(const Key('gm_nav_4')));
      await _advance(tester);
      await tester.tap(find.text('Sign out'));
      await _advance(tester);

      final demo = find.byKey(const Key('login_demo_supervisor'));
      await tester.ensureVisible(demo);
      await tester.tap(demo);
      await _advance(tester);
      expect(find.text('Omar Khalifa'), findsOneWidget);
      expect(find.text('Supervisor · Iraq'), findsOneWidget);
    });
  });
}
