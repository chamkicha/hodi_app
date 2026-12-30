import 'package:flutter/foundation.dart' show kDebugMode;

class Api {
  // Debug-only, opt-in, fully local identity environment. Production and
  // normal debug builds keep their existing central authentication URLs.
  static const bool localAuth = kDebugMode &&
      bool.fromEnvironment('HODI_LOCAL_AUTH', defaultValue: false);
  static const String baseUrl = localAuth
      ? 'https://www.kadijanja.co.tz/api'
      : 'https://www.kadijanja.co.tz/api';

  static const String hodiUrl = localAuth
      ? 'http://127.0.0.1:8003/api'
      : 'https://auth.hodiapp.co.tz/api';

  static const String mwenyenyumbaLocalUrl = 'http://127.0.0.1:8001/api';
  static const String mwenyenyumbaLiveUrl =
      'https://mwenyenyumba.hodiapp.co.tz/api';

  // Isolate test tokens, active events and cached profiles from live sessions.
  // The production preference keys remain unchanged.
  static String sessionKey(String key) => localAuth ? 'hodi_local_$key' : key;

  // 🔐 Authentication & Session Endpoints
  static const String login = "$hodiUrl/login";
  static const String register = "$hodiUrl/register";

  // 🛡️ Account Activation & OTP Endpoints
  static const String submitOtp = "$hodiUrl/register/submit_otp";
  static const String resendOtp = "$hodiUrl/resend-otp";

  // 🔑 Password Recovery Action Endpoints (✨ Added for Account Reset Loops)
  static const String forgotPassword = "$hodiUrl/forgot-password";
  static const String resetPassword = "$hodiUrl/reset-password";

  // 📅 Platform Services Endpoints
  static const String eventsList = "$baseUrl/events/list";
}