# HODI APP SUPERAPP — Build 12

The Super App landing screen is restored from the original user-supplied build 8 source.
Build 11 functionality is retained. All eight original service slots (including the
original repeated Jikoni shortcut), four banners, original 4-column/2-row grid,
Discover image cards, fonts, background, colors, spacing and floating menu are
preserved at default settings. No additional service descriptions or Planned text
are displayed. Existing banner text and action labels are retained.

A small red lock badge overlays existing icon artwork on unavailable shortcuts,
notifications, banner action buttons and Discover cards. Locked buttons have null
callbacks and guarded routes. Discover retains the original artwork and layout but
uses category titles (Events, Property, Food) instead of unverified sample listings.
Local search is still functional. The optional public-wide visibility setting
HODI_SHOW_PLANNED_FEATURES=false remains supported.

The same lock treatment replaces added Planned labels and lengthy descriptions in
Kadijanja and profile settings; their existing controls remain inactive. The
Mwenyenyumba design and all API/service files are unchanged from build 11.

Version: 1.0.0+12. Test on the development Mac:
    flutter clean
    flutter pub get
    flutter analyze
    flutter test
    flutter build ipa --release

The build 11 review response is updated to explain the red lock indicator.
No live API operations were performed. Flutter/Dart/Xcode are not installed in
this environment; tests added in this source package must be run on the Mac.
