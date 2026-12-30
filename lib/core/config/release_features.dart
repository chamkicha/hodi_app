/// Release-wide feature inventory. This is intentionally identical for every
/// account, device and build flavor: there is no reviewer-only experience.
///
/// Enable a pending feature only after implementing its real workflow, API
/// (where required), permissions, error/empty states and device tests. These
/// flags control navigation/visibility, not server authorization.
class ReleaseFeatures {
  ReleaseFeatures._();

  /// Build-wide display preference; never a reviewer/account-specific switch.
  /// It changes visibility only, not whether a workflow can be opened.
  static const bool showPlanned = bool.fromEnvironment(
    'HODI_SHOW_PLANNED_FEATURES', defaultValue: true,
  );

  static const bool mwenyenyumba = true;
  static const bool kadijanja = true;
  static const bool hamanamimi = false;
  static const bool jikoni = false;
  static const bool homeNotifications = false;
  static const bool discover = false;
  static const bool kadijanjaReminders = true;
  static const bool kadijanjaRecharge = false;
  static const bool kadijanjaHowItWorks = false;
  static const bool profileSecurity = false;
  static const bool profileNotifications = false;
  static const bool profileSupport = false;

  // The scanner is an implemented Kadijanja workflow.
  static bool get scanner => kadijanja;

  static bool isKadijanjaTabAvailable(int index) {
    if (!kadijanja) return false;
    return switch (index) {
      0 || 1 || 2 || 3 || 6 => true,
      4 => kadijanjaReminders,
      5 => kadijanjaRecharge,
      _ => false,
    };
  }
}
