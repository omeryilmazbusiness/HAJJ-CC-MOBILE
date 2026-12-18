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

## Verification

```bash
flutter analyze
flutter test
```
