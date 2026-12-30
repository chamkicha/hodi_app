# HODI APP SUPERAPP — 1.0.0+11

Base: user-supplied HODI_APP_SUPERAPP_CLEAN(1).zip, pubspec build 8.
SHA-256: db343d6649be66dcec9215462a3d2160934616d502f021fba100eeaf83686ad6.
The previous build 10 was already delivered, so this revision uses build 11.

## Visible, inactive features
Hamanamimi, Jikoni, Tickets, Vitu Used, Dalali, Notifications, Discover/Explore more, Kadijanja Remind, Wallet/recharge, How it works, and Profile Password (change), Account Security, Notifications and Help & Support remain visible with short Planned labels/descriptions and disabled controls. Existing nonworking feature routes are guarded. No fictitious discover listings, guests or points balances are exposed. Password recovery remains available.

Local workflows such as filtering, copying a report link, sorting and choosing a view mode are intentionally active: they operate on existing records and do not require a separate API.

## Mwenyenyumba
- Scoped forest green, ivory and mint visual identity inspired by the reference.
- Property imagery on the landing page from the supplied assets; no fake property photos in record cards.
- Mobile navigation and adaptive tablet side menu, dashboard shortcut grid, financial cards, reports, occupancy.
- Properties, units, tenants, leases and payments: responsive cards and scrollable tables, search, sorting, expandable filters with reset. Properties support a compact two-column grid on typical phones. Unit browsing and adding are separate actions.
- Payment search/pagination use the existing API; local status and sorting apply to the current page.
- All existing API endpoints, methods, business request payloads and authentication services retained. The existing business APIs determine actual authorization and availability.
- Dashboard invitation points use the actual API balance and are explained as card sending capacity assigned by Kadijanja administrator.

## Build
Back up your working Mac project first, or extract into a separate directory. Preserve signing/team settings and machine-specific files. Use a Flutter SDK matching the project's Dart constraint (^3.11.4).

    flutter clean
    flutter pub get
    flutter analyze
    flutter test
    flutter build ipa --release

Default build displays inactive planned entries for every user.
Optional public-wide configuration (only if you decide to remove planned entries for all users):

    flutter build ipa --release --dart-define=HODI_SHOW_PLANNED_FEATURES=false

The setting only changes visibility. It does not unlock functionality and must not be used to create reviewer-specific behavior. Apple may still question visible inactive features under app completeness; decide before submitting.

Use docs/APPLE_REVIEW_RESPONSE.md after confirming review account access and preparing demo content. The response describes the available workflows; no credentials are embedded in this archive.

## Validation limitations
This release is source code, not a compiled IPA. Flutter, Dart and Xcode are unavailable in the editing environment. Static source and ZIP integrity checks were performed and additional widget tests are provided. Run analyzer/tests and confirm the exact iOS release build and production endpoints before sending the response. No production authentication, writes, guest messages or real payment requests were performed. Any server schema mismatch or inaccessible workspace must be resolved server-side; this build does not alter the backend.
