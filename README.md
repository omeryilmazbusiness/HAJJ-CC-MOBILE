# HAJJ 360 — Mobile (Flutter)

EMAAR Hajj Command Center mobile client (Android & iOS) connected to `HAJJ-CC-BE`.

## Running Locally

```bash
flutter pub get
flutter run
```

By default, the app connects to:
- Android emulator: `http://10.0.2.2:8090`
- iOS simulator: `http://localhost:8090`
- Tenant header (`X-Tenant`): `emaar`

Override configuration with `--dart-define`:

```bash
flutter run \
  --dart-define=API_BASE_URL=http://10.0.2.2:8090 \
  --dart-define=TENANT_SLUG=emaar \
  --dart-define=REQUIRED_PROFILE=GPM
```

## Sign-in and roles

The login screen signs in against `HAJJ-CC-BE` (`/api/v1/auth/login`, then
`/api/v1/me`) and opens the interface of the user's role:

- **Sector GM**, **Region Supervisor**, **Camp Manager**, **Amir** → the field
  screens (`lib/features/field`), with the scope and actions of that role
- any other role → account overview

The field screens still run on **mock data**
(`lib/features/field/data/mock_data.dart`); only signing in and out is real.
The user's backend permissions decide which actions they offer (e.g. only a
role with `announcement.publish` can publish announcements). Two steps of the
approved screens are offered although the backend's default roles do not grant
them yet: a Camp Manager checking tasks (`task.verify`) and an Amir finishing
a task (`task.submit_test`).

For an offline demo without the backend, build with
`--dart-define=MOCK_AUTH=true`: the login screen then offers demo accounts
(Sector GM, Region Supervisor, Camp Manager, Amir). Every build, mock or not,
opens on the login screen; only a remembered real session ("Keep me signed
in") skips it.

On web, the backend must allow the app's origin in `CORS_ALLOWED_ORIGINS`.

## Structure

- `lib/core/ui`: icons (drawn from the same paths as the web app), motion and
  the shared parts of every screen. All motion stops when the device asks for
  less motion.
- `lib/features/field`: one `FieldController` per signed-in role holds the
  state; `pages` and `widgets` show it.
- `assets/fonts`: Inter, Noto Sans Arabic and JetBrains Mono (OFL), bundled.

## Verification

```bash
flutter analyze
flutter test
```
