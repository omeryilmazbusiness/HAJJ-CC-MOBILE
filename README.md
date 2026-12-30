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

The field screens show real data (`LiveFieldController`): issues, tasks with
their tents and photos, the team, places with their scores, announcements and
the profile photo. The app reads everything once, every 30 seconds what has
changed, and shows a line when the connection is gone. The user's backend
permissions decide which actions they offer (e.g. only a role with
`announcement.publish` can publish announcements).

Without a backend yet, and therefore left out: notification choices, who is
online, blocks of a camp (its tents are shown instead) and messages inside the
app (the button opens the phone's own messages).

For an offline demo without the backend, build with
`--dart-define=MOCK_AUTH=true`: the login screen then offers demo accounts
(Sector GM, Region Supervisor, Camp Manager, Amir) on sample data
(`lib/features/field/data/mock_data.dart`). Every build, mock or not,
opens on the login screen; only a remembered real session ("Keep me signed
in") skips it.

On web, the backend must allow the app's origin in `CORS_ALLOWED_ORIGINS`; it
passes the same list on to the file storage.

## Structure

- `lib/core/ui`: icons (drawn from the same paths as the web app), motion and
  the shared parts of every screen. All motion stops when the device asks for
  less motion.
- `lib/features/field`: one `FieldController` per signed-in role holds the
  state, live or sample; `FieldApi` calls the backend, `FieldMapper` turns its
  answers into the models; `pages` and `widgets` show them.
- `assets/fonts`: Inter, Noto Sans Arabic and JetBrains Mono (OFL), bundled.

## Verification

```bash
flutter analyze
flutter test
```
