# Workflow 02 — Mobile installation

Patch your current `hodi_app_new` Flutter source; do not replace the existing central AuthProvider or service endpoints. No new Flutter packages required.

```sh
pwd
ls pubspec.yaml
unzip -o "$HOME/Downloads/hodi_mwenyenyumba_workflow02_mobile_patch.zip" -d .
flutter pub get
flutter test test/mwenyenyumba_access_service_test.dart
flutter analyze lib/screens/mwenyenyumba test/mwenyenyumba_access_service_test.dart
flutter run
```

Default Mwenyenyumba API base URL (from the web project's existing domain references): `https://mwenyenyumba.hodiapp.co.tz/api`. That server must have Workflow 02 deployed before running the mobile module. For a trusted HTTPS staging server, run:

```sh
flutter run --dart-define=MWENYENYUMBA_API_URL=https://your-trusted-staging-domain.example/api
```

Replace the example with the actual trusted host, using the API path. HTTPS is required; redirects are refused. Do not use a real HODI Bearer token against a public tunnel or untrusted host.

1. Sign in using existing HODI login, then select Mwenyenyumba. The same `AuthProvider.token` is sent in the `Authorization` header to `POST /api/v1/session`.
2. Verification screen blocks entry until the response is successful and platform 2 context is validated. A new central-registered Owner can initialize their first local account; no central role is assigned by this service.
3. The existing property prototype shows the verified account and role; all sample values are marked preview-only. Workflow 04 will redesign the main UI and later workflows connect each business screen.
4. For 401, the user may explicitly sign in again through existing HODI login. 403, 409, network errors and server outages never automatically clear the shared token or sign out of Kadijanja. Retry or return to HODI. The module revalidates when the shared token changes and on app resume.
5. Verify entering Kadijanja still uses the same token. Test a staff account, disabled account, revoked token and connection failure. No real token should be sent in screenshots, logs, or chat.

The original project had generated Linux/Windows plugin artifacts and IDE metadata. The full updated archive excludes generated ephemeral Flutter directories and `.flutter-plugins-dependencies`; `flutter pub get` regenerates them. The patch leaves all of your local copies alone.

Flutter/Dart are unavailable in the packaging environment, so Flutter tests and compilation must be executed on your MacBook. The API service tests are included and use only synthetic tokens and MockClient. Existing generic template widget test is not part of this targeted verification.
