import '../screens/kadijanja/data/mobile_data.dart';

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/api.dart';

class AuthProvider extends ChangeNotifier {
  // =====================================================
  // SESSION STATE
  // =====================================================

  String? token;
  String? activeEventCode;

  bool isLoading = false;

  bool get isAuthenticated =>
      token != null && token!.trim().isNotEmpty;

  bool _disposed = false;

  // =====================================================
  // SAFE STATE NOTIFICATION
  // =====================================================

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void _setLoading(bool value) {
    if (_disposed) return;

    isLoading = value;
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  // =====================================================
  // RESPONSE HELPERS
  // =====================================================

  Map<String, dynamic> _decodeResponse(
      http.Response response,
      ) {
    try {
      final decoded = jsonDecode(response.body);

      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('AUTH RESPONSE PARSING ERROR: $e');
      }
    }

    return {};
  }

  bool _isHtmlResponse(http.Response response) {
    final body = response.body.trimLeft().toLowerCase();

    return body.startsWith('<!doctype html') ||
        body.startsWith('<html');
  }

  String _responseMessage(
      Map<String, dynamic> data,
      String fallback,
      ) {
    final message = data['message'];

    if (message is String && message.trim().isNotEmpty) {
      return message;
    }

    final errors = data['errors'];

    if (errors is Map && errors.isNotEmpty) {
      final first = errors.values.first;

      if (first is List && first.isNotEmpty) {
        return first.first.toString();
      }

      if (first != null) {
        return first.toString();
      }
    }

    return fallback;
  }

  void _logResponse(
      String action,
      http.Response response,
      ) {
    if (!kDebugMode) return;

    debugPrint('========== HODI $action ==========');
    debugPrint('HTTP STATUS: ${response.statusCode}');
    debugPrint('REASON: ${response.reasonPhrase}');
    debugPrint(
      'BODY LENGTH: ${response.bodyBytes.length} bytes',
    );

    // Avoid logging raw authentication responses because
    // they can contain access tokens and personal data.

    debugPrint('========== END $action ==========');
  }

  // =====================================================
  // SAVE AUTHENTICATED SESSION
  // =====================================================

  Future<void> _saveSessionToken(String newToken) async {
    final normalized = newToken.trim();

    if (normalized.isEmpty) {
      throw const FormatException(
        'Authentication token is empty.',
      );
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(Api.sessionKey('token'), normalized);

    token = normalized;
    _notify();

    if (kDebugMode) {
      debugPrint('AUTH SESSION: Token saved successfully.');
    }
  }

  // =====================================================
  // CLEAR LOCAL SESSION
  // =====================================================
  //
  // Used after:
  // - Account deactivation
  // - Account deletion
  // - Expired authentication
  // - Normal logout
  //
  // IMPORTANT:
  // No network request.
  // No navigation.
  // No BuildContext.
  //
  // Safe to call when the backend has already revoked
  // the user's Sanctum token.
  // =====================================================

  Future<void> clearLocalSession() async {
    if (kDebugMode) {
      debugPrint(
        '========== HODI CLEAR LOCAL SESSION ==========',
      );
    }

    final prefs = await SharedPreferences.getInstance();

    // Clear the in-memory session first, without
    // removing the AuthProvider instance.
    token = null;
    activeEventCode = null;
    MobileData.clearSession();

    // Remove locally persisted credentials.
    for (final key in [
      'token',
      'access_token',
      'refresh_token',
      'active_event',
      'hodi_user_profile',
    ]) {
      await prefs.remove(Api.sessionKey(key));
    }

    _notify();

    if (kDebugMode) {
      debugPrint('AUTH SESSION: Cleared.');
      debugPrint('TOKEN AVAILABLE: $isAuthenticated');
      debugPrint(
        '========== END CLEAR LOCAL SESSION ==========',
      );
    }
  }

  // =====================================================
  // LOGIN
  // =====================================================
  //
  // Preserves:
  // login(String username, String password)
  //
  // Preserves redirect_to and status_code so LoginView
  // can handle activation/blocked/inactive responses.
  // =====================================================

  Future<Map<String, dynamic>> login(
      String username,
      String password,
      ) async {
    _setLoading(true);

    try {
      if (kDebugMode) {
        debugPrint(
          'AUTH LOGIN REQUEST: ${Api.login}',
        );
      }

      final response = await http
          .post(
        Uri.parse(Api.login),
        headers: {
          'Accept': 'application/json',
        },
        body: {
          'username': username,
          'password': password,
        },
      )
          .timeout(const Duration(seconds: 25));

      _logResponse('LOGIN', response);

      if (_isHtmlResponse(response)) {
        return {
          'success': false,
          'status_code': response.statusCode,
          'message':
          'Server routing path error. Web content was returned instead of JSON.',
        };
      }

      final data = _decodeResponse(response);

      if (response.statusCode == 200) {
        final rawToken = data['token'];

        if (rawToken == null ||
            rawToken.toString().trim().isEmpty) {
          return {
            'success': false,
            'status_code': 200,
            'message':
            'Authentication succeeded but the server did not return an access token.',
          };
        }

        await _saveSessionToken(rawToken.toString());

        return {
          'success': true,
        };
      }

      return {
        'success': false,
        'status_code':
        data['status_code'] ?? response.statusCode,
        'message': _responseMessage(
          data,
          'Authentication failed.',
        ),
        'redirect_to': data['redirect_to'],
      };
    } catch (e) {
      if (kDebugMode) {
        debugPrint('LOGIN ERROR: $e');
      }

      return {
        'success': false,
        'status_code': 500,
        'message':
        'Unable to connect to the server. Please check your internet connection.',
      };
    } finally {
      _setLoading(false);
    }
  }

  Future<Map<String, dynamic>> passwordless(String action, Map<String, dynamic> payload) async {
    _setLoading(true);
    final client = http.Client();
    try {
      final req = http.Request('POST', Uri.parse('${Api.hodiUrl}/auth/otp/$action'))
        ..followRedirects = false
        ..headers.addAll({'Accept':'application/json','Content-Type':'application/json'})
        ..body = jsonEncode(payload);
      if (action.startsWith('contact/')) {
        if (!isAuthenticated) return {'success':false,'message':'Sign in first.'};
        req.headers['Authorization'] = 'Bearer $token';
      }
      final response = await http.Response.fromStream(await client.send(req).timeout(const Duration(seconds: 25))).timeout(const Duration(seconds: 25));
      final data = _decodeResponse(response);
      if (response.statusCode != 200 || data['status'] != true) {
        return {'success':false, 'message': _responseMessage(data, 'Unable to verify your request.')};
      }
      if (action == 'verify') {
        final newToken = data['token'];
        if (newToken is! String || newToken.trim().isEmpty) return {'success':false,'message':'Missing authentication token.'};
        await _saveSessionToken(newToken);
      }
      return {...data, 'success':true};
    } catch (_) {
      return {'success':false,'message':'Unable to reach HODI. Try again.'};
    } finally {
      client.close();
      _setLoading(false);
    }
  }

  // =====================================================
  // REGISTER
  // =====================================================

  Future<Map<String, dynamic>> register({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required String password,
  }) async {
    _setLoading(true);

    try {
      final response = await http
          .post(
        Uri.parse(Api.register),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'first_name': firstName,
          'last_name': lastName,
          'email': email.isEmpty ? null : email,
          'phone': phone,
          'password': password,
          'password_confirmation': password,
        }),
      )
          .timeout(const Duration(seconds: 25));

      _logResponse('REGISTER', response);

      if (_isHtmlResponse(response)) {
        return {
          'success': false,
          'status_code': response.statusCode,
          'message':
          'System interface mismatch. The server returned HTML instead of JSON.',
        };
      }

      final responseData = _decodeResponse(response);

      if (response.statusCode == 201) {
        return {
          'success': true,
          'message': _responseMessage(
            responseData,
            'Registration successful.',
          ),
        };
      }

      return {
        'success': false,
        'status_code':
        responseData['status_code'] ??
            response.statusCode,
        'redirect_to': responseData['redirect_to'],
        'message': _responseMessage(
          responseData,
          'Registration failed.',
        ),
      };
    } catch (e) {
      if (kDebugMode) {
        debugPrint('REGISTER ERROR: $e');
      }

      return {
        'success': false,
        'status_code': 500,
        'message':
        'Unable to connect to the server. Please check your internet connection.',
      };
    } finally {
      _setLoading(false);
    }
  }

  // =====================================================
  // FORGOT PASSWORD
  // =====================================================

  Future<Map<String, dynamic>> forgotPassword(
      String username,
      ) async {
    _setLoading(true);

    try {
      final response = await http
          .post(
        Uri.parse(Api.forgotPassword),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'username': username,
        }),
      )
          .timeout(const Duration(seconds: 25));

      _logResponse('FORGOT PASSWORD', response);

      if (_isHtmlResponse(response)) {
        return {
          'success': false,
          'status_code': response.statusCode,
          'message':
          'API route path mismatch. Please verify the server configuration.',
        };
      }

      final responseData = _decodeResponse(response);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': _responseMessage(
            responseData,
            'Reset code dispatched successfully.',
          ),
          'data': responseData['data'],
        };
      }

      return {
        'success': false,
        'status_code':
        responseData['status_code'] ??
            response.statusCode,
        'message': _responseMessage(
          responseData,
          'Account validation failed.',
        ),
      };
    } catch (e) {
      if (kDebugMode) {
        debugPrint('FORGOT PASSWORD ERROR: $e');
      }

      return {
        'success': false,
        'status_code': 500,
        'message':
        'Server communication issue. Please check your network connection.',
      };
    } finally {
      _setLoading(false);
    }
  }

  // =====================================================
  // RESET PASSWORD
  // =====================================================

  Future<Map<String, dynamic>> resetPassword({
    required int userId,
    required String otp,
    required String password,
  }) async {
    _setLoading(true);

    try {
      final response = await http
          .post(
        Uri.parse(Api.resetPassword),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'user_id': userId,
          'otp': otp,
          'password': password,
          'password_confirmation': password,
        }),
      )
          .timeout(const Duration(seconds: 25));

      _logResponse('RESET PASSWORD', response);

      if (_isHtmlResponse(response)) {
        return {
          'success': false,
          'status_code': response.statusCode,
          'message':
          'Server returned an invalid response format.',
        };
      }

      final responseData = _decodeResponse(response);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': _responseMessage(
            responseData,
            'Password configuration successfully updated.',
          ),
        };
      }

      return {
        'success': false,
        'status_code':
        responseData['status_code'] ??
            response.statusCode,
        'message': _responseMessage(
          responseData,
          'Unable to finalize password reset.',
        ),
      };
    } catch (e) {
      if (kDebugMode) {
        debugPrint('RESET PASSWORD ERROR: $e');
      }

      return {
        'success': false,
        'status_code': 500,
        'message':
        'Server communication error. Please try again.',
      };
    } finally {
      _setLoading(false);
    }
  }

  // =====================================================
  // LOAD TOKEN
  // =====================================================
  //
  // Synchronizes SharedPreferences with AuthProvider.
  // No navigation is performed.
  // =====================================================

  Future<void> loadToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final storedToken = prefs.getString(Api.sessionKey('token'));

      token = storedToken != null &&
          storedToken.trim().isNotEmpty
          ? storedToken.trim()
          : null;

      _notify();

      if (kDebugMode) {
        debugPrint(
          'AUTH LOAD TOKEN: ${isAuthenticated ? "AVAILABLE" : "NOT AVAILABLE"}',
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('LOAD TOKEN ERROR: $e');
      }

      token = null;
      _notify();
    }
  }

  // =====================================================
  // ACTIVE EVENT
  // =====================================================

  Future<void> setActiveEvent(String code) async {
    activeEventCode = code;

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(Api.sessionKey('active_event'), code);

    _notify();
  }

  Future<void> loadActiveEvent() async {
    final prefs = await SharedPreferences.getInstance();

    activeEventCode = prefs.getString(Api.sessionKey('active_event'));

    _notify();
  }

  // =====================================================
  // LOGOUT
  // =====================================================
  //
  // Preserves the existing method:
  // await auth.logout();
  //
  // This provider's logout is local-only.
  // It does not call Laravel /logout.
  // =====================================================

  Future<void> logout() async {
    await clearLocalSession();
  }

  // =====================================================
  // VERIFY OTP
  // =====================================================
  //
  // Preserves:
  // verifyOtp({required email, required otp})
  //
  // Saves Sanctum token when returned.
  // =====================================================

  Future<Map<String, dynamic>> verifyOtp({
    required String email,
    required String otp,
  }) async {
    _setLoading(true);

    try {
      final response = await http
          .post(
        Uri.parse(Api.submitOtp),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'email': email,
          'otp': otp,
        }),
      )
          .timeout(const Duration(seconds: 25));

      _logResponse('VERIFY OTP', response);

      if (_isHtmlResponse(response)) {
        return {
          'success': false,
          'message':
          'System output configuration error. Processing aborted.',
        };
      }

      if (response.statusCode == 200) {
        final responseData = _decodeResponse(response);

        final rawToken = responseData['token'];

        if (rawToken != null &&
            rawToken.toString().trim().isNotEmpty) {
          await _saveSessionToken(
            rawToken.toString(),
          );
        }

        return {
          'success': true,
          'message': _responseMessage(
            responseData,
            'Account successfully activated.',
          ),
        };
      }

      final responseData = _decodeResponse(response);

      return {
        'success': false,
        'message': _responseMessage(
          responseData,
          'The activation code entered is invalid or has expired.',
        ),
      };
    } catch (e) {
      if (kDebugMode) {
        debugPrint('VERIFY OTP ERROR: $e');
      }

      return {
        'success': false,
        'message':
        'Activation processing error. Please try again later.',
      };
    } finally {
      _setLoading(false);
    }
  }

  // =====================================================
  // RESEND OTP
  // =====================================================

  Future<Map<String, dynamic>> resendOtp({
    required String email,
  }) async {
    _setLoading(true);

    try {
      final response = await http
          .post(
        Uri.parse(Api.resendOtp),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'email': email,
        }),
      )
          .timeout(const Duration(seconds: 25));

      _logResponse('RESEND OTP', response);

      if (_isHtmlResponse(response)) {
        return {
          'success': false,
          'message':
          'Unable to process the server response.',
        };
      }

      final responseData = _decodeResponse(response);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': _responseMessage(
            responseData,
            'A fresh activation code has been sent!',
          ),
        };
      }

      return {
        'success': false,
        'message': _responseMessage(
          responseData,
          'Failed to resend activation code.',
        ),
      };
    } catch (e) {
      if (kDebugMode) {
        debugPrint('RESEND OTP ERROR: $e');
      }

      return {
        'success': false,
        'message':
        'Unable to process request. Check your internet connection.',
      };
    } finally {
      _setLoading(false);
    }
  }
}
