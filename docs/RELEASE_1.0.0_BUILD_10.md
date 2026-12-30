# HODI APP SUPERAPP — 1.0.0+10

## What's changed

This release retains the planned service menu and banners while making every
unimplemented entry noninteractive. No placeholder opens a fake page, login
screen, sample balance or payment flow. The previous source and art for future
services remain available in the project. All users see the same configuration.

Mwenyenyumba uses a distinct HODI property-management design with deep green,
soft mint, ivory, native system fonts and existing HODI property imagery. Its
landing, dashboard, properties, units, tenants, leases and payments have updated
screen structure and visual styling. The menu adapts between phone bottom
navigation and tablet side navigation. The record pages support responsive
cards/grid and horizontally scrollable tables with the same original actions.
Existing forms use the scoped theme; the property detail route captures it too.
No mock property records or invented API fields were introduced.

## Planned features — visible and disabled by default

| Location | Item | Description | Implementation still required |
|---|---|---|---|
| Home banner and services | Hamanamimi | Arrange home and office moves. | Moving-service catalogue, scheduling, bookings, status and backend authorization. |
| Home banner and services | HODI Jikoni | Order meals and arrange delivery. | Food catalogue, cart, orders, delivery and payment workflow. |
| Home services | Tickets | Find and purchase event tickets. | Live events/ticket inventory, booking, payment and ticket access. |
| Home services | Vitu Used | Buy and sell second-hand goods. | Listings, listing creation, search, moderation and seller/buyer workflows. |
| Home services | Dalali | Find properties through brokers. | Live broker/property catalogue, contact and enquiry flows. |
| Home | Discover / Explore more | Browse events, property listings and food offers. | Real catalogue, search and navigation instead of hardcoded examples. |
| Home | Notifications | Receive account and service updates. | Notification retrieval, unread state and delivery integration. |
| Kadijanja menu | Reminders | Send reminders to event guests. | Real guest selection, scheduling/sending, confirmation and error handling. |
| Kadijanja menu | Wallet / recharge | View and manage invitation-card allocations. | Real administrator-backed allocation/history and any approved recharge workflow, if introduced. No purchase or fabricated credit balance is exposed. |
| Kadijanja landing | How it works? | Guided event, invitation and guest-check-in walkthrough. | Complete, tested guidance content. |
| Profile | Password | Change an existing password; recovery remains separate. | Configured authenticated change-password endpoint. |
| Profile | Account Security | Security preferences and account protection. | Real security settings and API. |
| Profile | Notifications | Choose account/service alerts. | Preferences persistence and notification integration. |
| Profile | Help & Support | Help articles and account assistance. | Actual support resources and support request workflow. |

## Working workflows retained
- HODI shared authentication, password recovery, registration, public login/guest
  paths, profile, account deletion/deactivation, Kadijanja and scanner.
- Kadijanja event, guest, invitation and QR workflows. Invitation points measure
  the number of cards the user can send; assigned by the Kadijanja administrator.
- Mwenyenyumba shared authentication/access gate and existing API endpoints for
  dashboard, property/unit/tenant/lease CRUD, recording payments, receipt links,
  reports and exports. No backend changes.
- Property filters: type/region/search and name/unit count sorting. Units:
  selected property, availability/search and name/rent sorting. Tenants:
  status/search and name sorting. Leases: status, selected unit, search,
  payment status and end date sorting. Payments: server reference search and
  pagination; status and sort reflect the current page, not all payments.
- Tablet layout is adaptive; no artificial photos attached to real property records.

## Release configuration

Default: show planned entries with disabled controls and descriptions.
Every pending API feature remains disabled. The compile-time setting only hides/
shows the previews and must be applied to the entire public release, not a
reviewer-specific or account-specific experience.

```bash
flutter build ipa --release
# Optional: omit planned entries for every user in the public build
flutter build ipa --release --dart-define=HODI_SHOW_PLANNED_FEATURES=false
```

Apple previously asked for access to all available features and populated demo
accounts under Guideline 2.1. Visible planned entries could still be questioned
as incomplete, even if disabled; the optional public-wide hide configuration
reduces that risk. Do not imply that planned services are functional. Supply
real demo credentials, authorized property account data, sample invitation
records and truthful explanations in App Review Information. Confirm the
existing demo account and any additional account types yourself.

## Install / validation

The archive contains the full Flutter source, platform projects, assets and
lockfile. It uses version 1.0.0+10, following build 9. If build 10 is already used,
choose a higher unused build number before uploading.

Extract into a separate directory or back up the existing checkout first.
Preserve local signing credentials and machine-specific settings.

```bash
flutter clean
flutter pub get
flutter analyze
flutter test
flutter test --dart-define=HODI_SHOW_PLANNED_FEATURES=false
flutter build ipa --release
```

Test login and guest entry, iPad/mobile responsive layout, all CRUD actions,
card/table actions, filters, pagination and reports with authorized test data.
No Flutter/Dart/Xcode SDK was available in the editing environment. The Dart
files were checked for balanced delimiters and existing Mwenyenyumba request
lines were compared against build 9. Updated tests are included but not executed.
No production credentials were embedded, no live API calls were made, and no
production records were modified. This is a source bundle, not a compiled IPA.
