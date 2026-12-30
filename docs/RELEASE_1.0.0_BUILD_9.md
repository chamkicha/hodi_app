# HODI APP SUPERAPP — production release candidate 1.0.0+9

## Objective
Publish the genuinely implemented services only. Work-in-progress screens and
artwork remain in source control for gradual activation after implementation.
Every user sees the same release feature set; no reviewer-only switches,
special authentication, or fake production data were added.

## Release feature inventory
| Area | Status | Evidence / reason |
| --- | --- | --- |
| Kadijanja | Visible | Event list/creation; summary; guest and contribution records; invitation generation, edit, send and delete; event reports; QR/manual verification all have request handlers. |
| HODI Mwenyenyumba | Visible | Shared-token access gate, dashboard, properties, units, tenants, leases, payments and reports have API request handlers. |
| HODI Auth/profile | Visible | Password login, passwordless OTP, registration, password recovery, profile retrieval/edit, email verification, logout, account deactivation and deletion have existing handlers. |
| Home search | Visible | Searches enabled service shortcuts locally; no remote catalogue is needed. |
| Home scanner | Visible | Kadijanja event lookup, QR detection, manual search and verification APIs; now requires the existing shared authenticated session. |
| HODI Jikoni | Hidden | No food-ordering module or endpoint integration. |
| Hamanamimi | Hidden | No moving-service module or booking integration. |
| Tickets, Vitu Used, Dalali | Hidden | Shortcuts had no service route or API implementation. |
| Discover and Explore more | Hidden | Static event/property/food listings and placeholder actions. |
| Home notifications | Hidden | Placeholder page. |
| Kadijanja reminders | Hidden | Hardcoded sample guests and nonfunctional reminder button. |
| Kadijanja recharge/wallet | Hidden | Hardcoded points balance and payment button with no handler; no in-app recharge implementation. |
| Kadijanja How it works? | Hidden | Empty button handler. |
| Profile Password (change) | Hidden | ProfileApi.changePassword is null. Existing password recovery remains available. |
| Profile Account Security, Notifications, Help & Support | Hidden | Placeholder messages, not functional settings. |

## Points
The Kadijanja dashboard still retrieves its balance from the existing
`/events/summary` API's `credit_point` field. It now labels the balance
"Invitation Points" and explains that points measure invitation sending capacity
and are allocated by the Kadijanja administrator. It does not display a fabricated
balance if the API omits the field, or present a purchase/recharge action.
The backend remains responsible for entitlement enforcement. No backend payment
or points policy was changed.

## Gradual activation
`lib/core/config/release_features.dart` centralizes release-wide visibility.
Before changing any pending flag to true:
1. Implement the real route, data/API and actions, and remove placeholder content.
2. Confirm backend authorization and account isolation, as appropriate.
3. Test normal, empty, unavailable, denied and retry states.
4. Test on Android and iPhone/iPad, then release the change for all users.
For Tickets, Vitu Used and Dalali specifically, first add a real ServiceType,
navigation handler and API-backed module; their existing artwork is retained.
The profile password action instead checks its actual configured API endpoint.

## Install and validate on the development Mac
Use a backup or unpack into a separate folder first. If merging over an existing
checkout, keep local signing credentials, the existing .git directory and
machine-specific settings. No private signing credentials are included.

```bash
cd ~/developer/projects/hodi_app_new
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build ipa --release
```

The version in pubspec.yaml is 1.0.0+9 (incremented from build 8; use your
actual next available build number if already consumed). Production API URLs
and authentication configuration are unchanged. Do not enable local development
dart-defines for submission. The archive excludes regenerable local build
metadata and plugin symlinks, but preserves application source, assets, platform
project files and lockfiles.

## Review readiness checklist
- Test the exact release build on iPhone and iPad (especially iPad Air).
- Confirm the Apple demo phone/password works with the production Auth API.
- Populate the test account with sample Kadijanja events, guests and invitations,
  points, and a permitted Mwenyenyumba account/workspace with property records.
- Confirm each exposed workflow and the QR/manual verification flow with
  controlled test records. Avoid sending messages to real recipients.
- Supply any additional demo account types, test event codes and useful
  navigation instructions in App Review Information.
- Provide working support and privacy policy links in App Store Connect.
- Respond truthfully about the points allocation, including any associated
  out-of-app commercial arrangement if one exists.

## Validation scope
This is a source audit, not an end-to-end verification of external APIs.
Flutter and Dart are not installed in the authoring environment; the added
Flutter widget tests, analyzer and iOS build must be run on the development Mac.
No test login, backend edits, actual event messages or payment requests were
performed. The default feature visibility and ZIP integrity were checked
statically. Existing non-release source and assets are retained.
