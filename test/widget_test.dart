import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hajj_cc_mobile/app.dart';
import 'package:hajj_cc_mobile/core/config/app_config.dart';
import 'package:hajj_cc_mobile/core/i18n/app_locale.dart';
import 'package:hajj_cc_mobile/features/auth/data/auth_api_client.dart';
import 'package:hajj_cc_mobile/features/auth/data/token_store.dart';
import 'package:hajj_cc_mobile/features/auth/models/auth_models.dart';
import 'package:hajj_cc_mobile/features/auth/state/auth_controller.dart';
import 'package:hajj_cc_mobile/features/field/models/field_models.dart';
import 'package:hajj_cc_mobile/features/field/pages/field_shell.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _testConfig = AppConfig(
  apiBaseUrl: 'http://localhost:8090',
  tenantSlug: 'emaar',
  requiredProfile: '',
);

Map<String, dynamic> _tokensPayload({bool passwordChangeRequired = false}) {
  final now = DateTime.now().toUtc();
  return {
    'access_token': 'access-token-123',
    'token_type': 'Bearer',
    'access_expires_at': now.add(const Duration(minutes: 15)).toIso8601String(),
    'refresh_token': 'refresh-token-456',
    'refresh_expires_at': now.add(const Duration(days: 30)).toIso8601String(),
    'password_change_required': passwordChangeRequired,
  };
}

Map<String, dynamic> _mePayload({
  String tenantSlug = 'emaar',
  String roleName = 'GPM',
  int level = 1,
  String scopeType = 'company',
  List<String> permissions = const ['users.read'],
  bool passwordChangeRequired = false,
}) {
  return {
    'id': 'user-1',
    'email': 'gpm@emaar.sa',
    'phone': null,
    'full_name': 'GPM Commander',
    'status': 'active',
    'password_change_required': passwordChangeRequired,
    'scope_version': 1,
    'tenant': {'slug': tenantSlug, 'name': 'EMAAR'},
    'roles': [
      {
        'id': 'assign-1',
        'role_id': 'role-1',
        'role_name': roleName,
        'level': level,
        'scope_type': scopeType,
      },
    ],
    'permissions': permissions,
  };
}

void main() {
  group('AuthApiClient', () {
    test('login sends X-Tenant header and fetches /api/v1/me', () async {
      final calls = <String>[];
      final mockHttp = MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        expect(request.headers['X-Tenant'], 'emaar');

        if (request.url.path == '/api/v1/auth/login') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['identifier'], 'gpm@emaar.sa');
          expect(body['password'], 'Secret123!');
          expect(body['remember_device'], isTrue);
          return http.Response(
            jsonEncode(_tokensPayload()),
            200,
            headers: {'content-type': 'application/json'},
          );
        }

        if (request.url.path == '/api/v1/me') {
          expect(request.headers['Authorization'], 'Bearer access-token-123');
          return http.Response(
            jsonEncode(_mePayload()),
            200,
            headers: {'content-type': 'application/json'},
          );
        }

        return http.Response('Not Found', 404);
      });

      final tokenStore = MemoryTokenStore();
      final client = AuthApiClient(
        config: _testConfig,
        tokenStore: tokenStore,
        httpClient: mockHttp,
      );

      final result = await client.login(
        identifier: ' gpm@emaar.sa ',
        password: 'Secret123!',
        rememberDevice: true,
      );

      expect(calls, ['POST /api/v1/auth/login', 'GET /api/v1/me']);
      expect(result.profile.fullName, 'GPM Commander');
      expect(tokenStore.accessToken, 'access-token-123');
      expect(await tokenStore.getRefreshToken(), 'refresh-token-456');
    });

    test('login revokes session when tenant slug mismatches', () async {
      var logoutCalled = false;
      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/v1/auth/login') {
          return http.Response(
            jsonEncode(_tokensPayload()),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path == '/api/v1/me') {
          return http.Response(
            jsonEncode(_mePayload(tenantSlug: 'other-company')),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path == '/api/v1/auth/logout') {
          logoutCalled = true;
          return http.Response('', 204);
        }
        return http.Response('Not Found', 404);
      });

      final tokenStore = MemoryTokenStore();
      final client = AuthApiClient(
        config: _testConfig,
        tokenStore: tokenStore,
        httpClient: mockHttp,
      );

      await expectLater(
        client.login(
          identifier: 'gpm@emaar.sa',
          password: 'Secret123!',
          rememberDevice: true,
        ),
        throwsA(
          isA<AuthApiError>().having(
            (e) => e.code,
            'code',
            AuthErrorCode.tenantMismatch,
          ),
        ),
      );
      expect(logoutCalled, isTrue);
      expect(tokenStore.accessToken, isNull);
    });

    test('maps HTTP 429 rate limit with Retry-After header', () async {
      final mockHttp = MockClient((request) async {
        return http.Response(
          jsonEncode({'code': 'rate_limited', 'message': 'Slow down'}),
          429,
          headers: {'content-type': 'application/json', 'retry-after': '42'},
        );
      });

      final client = AuthApiClient(
        config: _testConfig,
        tokenStore: MemoryTokenStore(),
        httpClient: mockHttp,
      );

      await expectLater(
        client.login(
          identifier: 'gpm@emaar.sa',
          password: 'wrong',
          rememberDevice: false,
        ),
        throwsA(
          isA<AuthApiError>()
              .having((e) => e.code, 'code', AuthErrorCode.rateLimited)
              .having((e) => e.retryAfterSeconds, 'retryAfterSeconds', 42),
        ),
      );
    });
  });

  group('LoginPage widget', () {
    testWidgets('validates empty fields, toggles EN/AR, and signs in', (
      tester,
    ) async {
      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/v1/auth/login') {
          return http.Response(
            jsonEncode(_tokensPayload()),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path == '/api/v1/me') {
          return http.Response(
            jsonEncode(_mePayload()),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path == '/api/v1/auth/logout') {
          return http.Response('', 204);
        }
        return http.Response('Not Found', 404);
      });

      final client = AuthApiClient(
        config: _testConfig,
        tokenStore: MemoryTokenStore(),
        httpClient: mockHttp,
      );
      final authController = AuthController(apiClient: client);
      final localeController = LocaleController();

      await tester.pumpWidget(
        HajjMobileApp(
          authController: authController,
          localeController: localeController,
        ),
      );
      await tester.pumpAndSettle();

      // Empty submit shows validation feedback
      final submitButton = find.byKey(const Key('login_submit_button'));
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pump();
      expect(
        find.descendant(
          of: find.byKey(const Key('login_feedback_banner')),
          matching: find.byType(Text),
        ),
        findsOneWidget,
      );

      // Switch to Arabic and back to English
      final arButton = find.byKey(const Key('lang_ar_button'));
      await tester.ensureVisible(arButton);
      await tester.tap(arButton);
      await tester.pump();
      expect(find.text('تسجيل الدخول'), findsWidgets);

      final enButton = find.byKey(const Key('lang_en_button'));
      await tester.ensureVisible(enButton);
      await tester.tap(enButton);
      await tester.pump();

      // Fill credentials and sign in
      await tester.enterText(
        find.byKey(const Key('login_identifier_field')),
        'gpm@emaar.sa',
      );
      await tester.enterText(
        find.byKey(const Key('login_password_field')),
        'Secret123!',
      );
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      // Authenticated screen displays user profile
      expect(find.text('GPM Commander'), findsOneWidget);
      expect(find.text('GPM'), findsOneWidget);

      // Sign out returns to login page
      await tester.tap(find.byKey(const Key('home_sign_out_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('login_submit_button')), findsOneWidget);

      authController.dispose();
      localeController.dispose();
    });

    for (final c in [
      (role: 'Sector GM', level: 20, scope: 'sector', shows: Role.gm),
      (role: 'Region Supervisor', level: 30, scope: 'region', shows: Role.sup),
      (role: 'Camp Manager', level: 40, scope: 'camp', shows: Role.cm),
      (role: 'Amir', level: 50, scope: 'block', shows: Role.amir),
    ]) {
      testWidgets('backend sign-in as ${c.role} opens its screens', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final mockHttp = MockClient((request) async {
          if (request.url.path == '/api/v1/auth/login') {
            return http.Response(
              jsonEncode(_tokensPayload()),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (request.url.path == '/api/v1/me') {
            return http.Response(
              jsonEncode(
                _mePayload(
                  roleName: c.role,
                  level: c.level,
                  scopeType: c.scope,
                  permissions: const ['task.read.subtree'],
                ),
              ),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('', 204);
        });
        final authController = AuthController(
          apiClient: AuthApiClient(
            config: _testConfig,
            tokenStore: MemoryTokenStore(),
            httpClient: mockHttp,
          ),
        );
        await tester.pumpWidget(HajjMobileApp(authController: authController));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('login_identifier_field')),
          'leader@emaar.sa',
        );
        await tester.enterText(
          find.byKey(const Key('login_password_field')),
          'Secret123!',
        );
        final submit = find.byKey(const Key('login_submit_button'));
        await tester.ensureVisible(submit);
        await tester.pump();
        await tester.tap(submit);
        for (var i = 0; i < 15; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        final shell = tester.widget<FieldShell>(find.byType(FieldShell));
        expect(shell.role, c.shows);
        expect(shell.permissions, ['task.read.subtree']);
        // A read-only account is not offered the actions.
        expect(find.byKey(const Key('report')), findsNothing);
        // No demo accounts when signing in against the backend.
        expect(find.byKey(const Key('login_demo_supervisor')), findsNothing);
        authController.dispose();
      });
    }
  });

  group('Opening the app', () {
    testWidgets('with no stored session lands on the login screen', (
      tester,
    ) async {
      final calls = <String>[];
      final apiClient = AuthApiClient(
        config: _testConfig,
        tokenStore: MemoryTokenStore(),
        httpClient: MockClient((request) async {
          calls.add(request.url.path);
          return http.Response('{}', 500);
        }),
      );
      final authController = AuthController(apiClient: apiClient);
      await tester.pumpWidget(HajjMobileApp(authController: authController));
      await tester.pump(const Duration(milliseconds: 300));
      expect(authController.phase, AuthPhase.unauthenticated);
      expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
      expect(calls, isEmpty);
      authController.dispose();
    });

    testWidgets('in mock mode starts signed out on the login screen', (
      tester,
    ) async {
      final authController = MockGmAuthController(
        apiClient: AuthApiClient(
          config: _testConfig,
          tokenStore: MemoryTokenStore(),
        ),
      );
      expect(authController.phase, AuthPhase.unauthenticated);
      expect(authController.user, isNull);
      await tester.pumpWidget(HajjMobileApp(authController: authController));
      await tester.pump(const Duration(milliseconds: 300));
      expect(authController.phase, AuthPhase.unauthenticated);
      expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
      authController.dispose();
    });
  });

  group('A session', () {
    Future<(AuthApiClient, MemoryTokenStore)> open(MockClient http) async {
      final store = MemoryTokenStore();
      await store.saveSession(
        accessToken: 'a',
        accessExpiresAt: DateTime.now(),
        refreshToken: 'r',
        rememberDevice: true,
      );
      return (
        AuthApiClient(config: _testConfig, tokenStore: store, httpClient: http),
        store,
      );
    }

    test('outlives a lost connection', () async {
      final (client, store) = await open(
        MockClient((_) async => throw http.ClientException('no network')),
      );
      await expectLater(
        client.refreshSessionTokens(),
        throwsA(isA<AuthApiError>()),
      );
      expect(await store.getRefreshToken(), 'r');
    });

    test('ends when the backend refuses it', () async {
      final (client, store) = await open(
        MockClient(
          (_) async => http.Response(
            '{"code":"invalid_refresh_token"}',
            401,
            headers: {'content-type': 'application/json'},
          ),
        ),
      );
      await expectLater(
        client.refreshSessionTokens(),
        throwsA(isA<AuthApiError>()),
      );
      expect(await store.getRefreshToken(), isNull);
    });
  });
}
