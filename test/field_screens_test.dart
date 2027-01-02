import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hajj_cc_mobile/app.dart';
import 'package:hajj_cc_mobile/core/config/app_config.dart';
import 'package:hajj_cc_mobile/core/i18n/app_locale.dart';
import 'package:hajj_cc_mobile/features/auth/data/auth_api_client.dart';
import 'package:hajj_cc_mobile/features/auth/data/token_store.dart';
import 'package:hajj_cc_mobile/features/auth/state/auth_controller.dart';
import 'package:hajj_cc_mobile/features/field/models/field_models.dart';
import 'package:hajj_cc_mobile/features/field/pages/capture_page.dart';
import 'package:material_ui/material_ui.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

/// Signs in with the demo account of [role] on a phone of [size].
Future<LocaleController> _open(
  WidgetTester tester,
  Role role, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final auth = MockGmAuthController(
    apiClient: AuthApiClient(
      config: const AppConfig(
        apiBaseUrl: 'http://localhost',
        tenantSlug: 'emaar',
        requiredProfile: '',
      ),
      tokenStore: MemoryTokenStore(),
    ),
  );
  final locale = LocaleController();
  addTearDown(auth.dispose);
  addTearDown(locale.dispose);
  await tester.pumpWidget(
    HajjMobileApp(authController: auth, localeController: locale),
  );
  await _settle(tester);
  await _tap(tester, switch (role) {
    Role.gm => 'login_demo_gm',
    Role.sup => 'login_demo_supervisor',
    Role.cm => 'login_demo_camp_manager',
    Role.amir => 'login_demo_amir',
  });
  return locale;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester tester, String key) async {
  final all = find.byKey(Key(key));
  if (all.evaluate().isEmpty) {
    // Of a list only what is on the screen is there.
    final list = find.byType(CustomScrollView).last;
    final at = tester.state<ScrollableState>(
      find.descendant(of: list, matching: find.byType(Scrollable)).first,
    );
    at.position.jumpTo(0);
    await tester.pump();
    while (all.evaluate().isEmpty &&
        at.position.pixels < at.position.maxScrollExtent) {
      at.position.jumpTo(at.position.pixels + 200);
      await tester.pump();
    }
  }
  final target = all.last;
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await _settle(tester);
}

/// The confirmation leaves by itself after about two seconds.
Future<void> _confirmed(WidgetTester tester) async {
  await _settle(tester);
  await _settle(tester);
  await _settle(tester);
}

void main() {
  setUp(() {
    CapturePage.picker = ({required video, required camera}) async =>
        video ? const Shot.video() : Shot.photo(_png);
  });

  testWidgets('Camp Manager takes an issue and sends the fix', (tester) async {
    await _open(tester, Role.cm);
    await _tap(tester, 'tab_issues');
    await _tap(tester, 'issue_ac');
    await _tap(tester, 'take');
    await _tap(tester, 'fixed');
    await _tap(tester, 'gallery');
    await _tap(tester, 'capture_next');
    await _tap(tester, 'capture_send');
    await _confirmed(tester);
    expect(find.text('In review'), findsWidgets);
    expect(find.byKey(const Key('fixed')), findsNothing);
  });

  testWidgets('Camp Manager hands a blocked issue up', (tester) async {
    await _open(tester, Role.cm);
    await _tap(tester, 'tab_issues');
    await _tap(tester, 'issue_leak');
    await _tap(tester, 'blocked');
    await _tap(tester, 'reason_0');
    await _tap(tester, 'reason_send');
    await _confirmed(tester);
    expect(find.text('With Supervisor'), findsWidgets);
    expect(find.byKey(const Key('blocked')), findsNothing);
  });

  testWidgets('Amir reports a problem in a few taps', (tester) async {
    await _open(tester, Role.amir);
    await _tap(tester, 'report');
    await _tap(tester, 'problem_1');
    await _tap(tester, 'gallery');
    await _tap(tester, 'capture_next');
    await _tap(tester, 'capture_send');
    await _confirmed(tester);
    expect(find.byKey(const Key('issue_own-1')), findsOneWidget);
  });

  testWidgets('GM publishes an announcement', (tester) async {
    await _open(tester, Role.gm);
    await _tap(tester, 'bell');
    await _tap(tester, 'news_new');
    await tester.enterText(find.byKey(const Key('news_title')), 'Gate 4 open');
    await _settle(tester);
    await _tap(tester, 'news_publish');
    await _confirmed(tester);
    await _tap(tester, 'bell');
    expect(find.text('Gate 4 open'), findsOneWidget);
  });

  testWidgets('only the GM can write announcements', (tester) async {
    await _open(tester, Role.sup);
    await _tap(tester, 'bell');
    expect(find.byKey(const Key('news_new')), findsNothing);
  });

  testWidgets('signing out returns to the login screen', (tester) async {
    await _open(tester, Role.sup);
    await _tap(tester, 'me');
    await _tap(tester, 'settings_sign_out');
    await _settle(tester);
    expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
    expect(find.byKey(const Key('settings_sign_out')), findsNothing);
  });

  // A browser draws everything again for every frame: a screen that never
  // comes to rest makes the phone warm and the app slow.
  for (final role in Role.values) {
    testWidgets('${role.name} screens come to rest', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures();
      await _open(tester, role);
      for (final tab in [
        if (role != Role.amir) 'home',
        'tasks',
        'issues',
        if (role != Role.amir) 'team',
      ]) {
        await _tap(tester, 'tab_$tab');
        await tester.pumpAndSettle(
          const Duration(milliseconds: 100),
          EnginePhase.sendSemanticsUpdate,
          const Duration(seconds: 5),
        );
      }
    });
  }

  // A layout that overflows fails the test by itself.
  for (final role in Role.values) {
    for (final arabic in [false, true]) {
      testWidgets(
        '${role.name} screens fit a small phone${arabic ? ' in Arabic' : ''}',
        (tester) async {
          final locale = await _open(tester, role, size: const Size(360, 640));
          if (arabic) {
            locale.setLocale(AppLocale.ar);
            await _settle(tester);
          }
          final amir = role == Role.amir;
          await _tap(tester, 'tab_tasks');
          await _tap(tester, switch (role) {
            Role.gm => 'task_hand',
            Role.sup => 'task_gen',
            Role.cm => 'task_power',
            Role.amir => 'task_fire',
          });
          await _tap(tester, 'back');
          await _tap(tester, 'tab_issues');
          await _tap(tester, switch (role) {
            Role.gm => 'issue_pump',
            Role.sup => 'issue_board',
            _ => 'issue_ac',
          });
          await _tap(tester, amir ? 'send_up' : 'blocked');
          await _tap(tester, 'sheet_close');
          await _tap(tester, 'back');
          if (!amir) {
            await _tap(tester, 'place_chip');
            await _tap(tester, 'sheet_close');
            await _tap(tester, 'tab_team');
            await _tap(tester, 'person_amir');
            await _tap(tester, 'back');
            await _tap(tester, 'tab_home');
          }
          await _tap(tester, 'me');
          expect(find.byKey(const Key('settings_sign_out')), findsOneWidget);
        },
      );
    }
  }
}
