# HODI Super App — Workflow 02 R2

Install this patch after Workflow 02 and its local HTTP support patch. Back up local source changes before extracting. The patch does not touch macOS Podfile, Xcode project or entitlements; retain the fixes already applied (macOS deployment target 12.0 and outgoing network client entitlement). No new dependencies.

```bash
cd "$HOME/developer/projects/hodi_app_new"
unzip -o "$HOME/Downloads/hodi_mwenyenyumba_workflow02_r2_mobile_patch.zip" -d .
flutter test --no-pub test/mwenyenyumba_access_service_test.dart
flutter test --no-pub --dart-define=HODI_LOCAL_AUTH=true test/mwenyenyumba_access_service_test.dart
```

The suite contains 14 tests. Run both modes without a separate property URL override.

## Fully local development on macOS / iOS Simulator

Start the existing HODI Auth Laravel application on `127.0.0.1:8002`, Mwenyenyumba on `127.0.0.1:8001` and (if testing it) Kadijanja on `127.0.0.1:8000`. All must use the matching local identity database. Set local Auth mode in the web project as explained in its R2 installation document. Use a test account, not production credentials.

```bash
flutter run -d macos --no-pub --dart-define=HODI_LOCAL_AUTH=true
```

The existing AuthProvider uses its normal login flow, with a local endpoint. The shared token is saved separately from live session preferences; local profile, event and logout operations use local preference keys. In local mode, the property API must be the exact loopback endpoint. The local flag is ignored in profile/release builds. Android emulator does not use the Mac loopback by default; this fully local configuration is currently intended for macOS/iOS Simulator, not physical devices. OS-level cleartext allowances may be needed for other targets.

## Mixed development (live Auth and local property server)

```bash
flutter run -d macos --no-pub --dart-define=MWENYENYUMBA_API_URL=http://127.0.0.1:8001/api
```

This leaves HODI Auth and Kadijanja live. It only succeeds if the local property API is configured against the authoritative live identity database; the stale local copy described in the development logs will still reject a newly issued live token. Prefer the fully local mode above. Use a test token over loopback HTTP only.

## Production

```bash
flutter run -d macos --no-pub
```

Defaults remain the existing live HODI Auth, Kadijanja and Mwenyenyumba HTTPS endpoints. Production builds cannot use HTTP for Mwenyenyumba. No additional login or token generation has been added. Existing production preference keys and login logic remain compatible.

The debug log now shows the validated property request URL and HTTP status, not the Bearer token or response body. Expected successful authenticated response: HTTP 200. The 401 message in debug mode explains issuer/database consistency. No package upgrades or database migrations are necessary.
