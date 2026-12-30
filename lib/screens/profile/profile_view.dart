
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/api.dart';
import '../../core/config/release_features.dart';
import '../../core/components/locked_feature_badge.dart';
import '../../providers/auth_provider.dart';
import '../login/login_view.dart';

// ==========================================================
// API ENDPOINTS
// ==========================================================

class ProfileApi {
  static String getProfile = '${Api.hodiUrl}/profile';

  static String deactivateAccount =
      '${Api.hodiUrl}/profile/deactivate';

  static String deleteAccount =
      '${Api.hodiUrl}/profile/delete';

  static String logout = '${Api.hodiUrl}/logout';

  // Add endpoints only when they are implemented.
  static const String updateProfile = '${Api.hodiUrl}/profile';
  static const String? changePassword = null;
}

// ==========================================================
// COLORS
// ==========================================================

const Color profileRed = Color(0xFFE53935);
const Color profileDark = Color(0xFF1A1C1E);
const Color profileMuted = Color(0xFF858A93);
const Color profileBackground = Color(0xFFF8F9FB);
const Color profileBorder = Color(0xFFECEEF1);

// ==========================================================
// PROFILE MODEL
// ==========================================================

class HodiUserProfile {
  final int? id;
  final String firstName;
  final String middleName;
  final String lastName;
  final String email;
  final String phone;
  final String avatarUrl;
  final bool isActive;
  final bool isBlocked;
  final bool isDeleted;
  final bool isAdmin;
  final String lastLoginAt;
  final String dob;
  final String gender;

  const HodiUserProfile({
    this.id,
    this.firstName = '',
    this.middleName = '',
    this.lastName = '',
    this.email = '',
    this.phone = '',
    this.avatarUrl = '',
    this.isActive = false,
    this.isBlocked = false,
    this.isDeleted = false,
    this.isAdmin = false,
    this.lastLoginAt = '',
    this.dob = '',
    this.gender = '',
  });

  String get name {
    final parts = [
      firstName,
      middleName,
      lastName,
    ].where((part) => part.trim().isNotEmpty);

    final fullName = parts.join(' ').trim();

    return fullName.isEmpty ? 'HODI User' : fullName;
  }

  String get status {
    if (isDeleted) return 'Deleted';
    if (isBlocked) return 'Blocked';
    if (isActive) return 'Active';
    return 'Inactive';
  }

  String get accountType =>
      isAdmin ? 'Administrator' : 'Member';

  factory HodiUserProfile.fromJson(
      Map<String, dynamic> json,
      ) {
    String text(dynamic value) =>
        value == null ? '' : value.toString().trim();

    bool flag(dynamic value) {
      if (value is bool) return value;
      if (value is num) return value == 1;
      return ['1', 'true', 'yes']
          .contains(text(value).toLowerCase());
    }

    return HodiUserProfile(
      id: int.tryParse(text(json['id'])),
      firstName: text(json['first_name']),
      middleName: text(json['middle_name']),
      lastName: text(json['last_name']),
      email: text(json['email']),
      phone: text(json['phone']),
      avatarUrl: text(json['profile_photo']),
      isActive: flag(json['is_active']),
      isBlocked: flag(json['is_blocked']),
      isDeleted: flag(json['is_deleted']),
      isAdmin: flag(json['is_admin']),
      lastLoginAt: text(json['last_login_at']),
      dob: text(json['dob']).split('T').first,
      gender: text(json['gender']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'first_name': firstName,
    'middle_name': middleName,
    'last_name': lastName,
    'email': email,
    'phone': phone,
    'profile_photo': avatarUrl,
    'is_active': isActive ? 1 : 0,
    'is_blocked': isBlocked ? 1 : 0,
    'is_deleted': isDeleted ? 1 : 0,
    'is_admin': isAdmin ? 1 : 0,
    'last_login_at': lastLoginAt,
    'dob': dob,
    'gender': gender,
  };
}

// ==========================================================
// PROFILE SCREEN
// ==========================================================

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  static const String _cacheKey = 'hodi_user_profile';

  HodiUserProfile user = const HodiUserProfile();

  bool isLoading = true;
  bool isProcessing = false;
  bool _isLeaving = false;

  String? loadError;
  String? actionMessage;
  bool actionIsError = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadProfile();
    });
  }

  // ========================================================
  // AUTHENTICATION
  // ========================================================

  String _sessionToken() {
    return context.read<AuthProvider>().token ?? '';
  }

  Map<String, String> _headers(String token) => {
    'Authorization': 'Bearer $token',
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  // ========================================================
  // INLINE MESSAGES
  // NO OVERLAY OR GLOBAL NOTIFICATION
  // ========================================================

  void _showMessage(
      String message, {
        bool error = false,
      }) {
    if (!mounted || _isLeaving) return;

    setState(() {
      actionMessage = message;
      actionIsError = error;
    });
  }

  Widget _inlineMessage(
      String message, {
        bool error = true,
      }) {
    final color = error
        ? profileRed
        : const Color(0xFF258B4C);

    return Container(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: error
            ? const Color(0xFFFFEEEE)
            : const Color(0xFFEAF8EF),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          Icon(
            error
                ? Icons.error_outline_rounded
                : Icons.check_circle_outline_rounded,
            color: color,
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
          IconButton(
            onPressed: () {
              if (mounted) {
                setState(() {
                  loadError = null;
                  actionMessage = null;
                });
              }
            },
            icon: Icon(
              Icons.close_rounded,
              color: color,
              size: 17,
            ),
          ),
        ],
      ),
    );
  }

  // ========================================================
  // RESPONSE HELPERS
  // ========================================================

  Map<String, dynamic> _decode(
      http.Response response,
      ) {
    try {
      final value = jsonDecode(response.body);

      if (value is Map) {
        return Map<String, dynamic>.from(value);
      }
    } catch (_) {}

    return {};
  }

  bool _successful(
      http.Response response,
      Map<String, dynamic> json,
      ) {
    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      return false;
    }

    final status = json['status'];

    return status == null ||
        status == true ||
        status == 1 ||
        status == '1';
  }

  String _message(
      Map<String, dynamic> json,
      String fallback,
      ) {
    final message = json['message'];

    if (message is String &&
        message.trim().isNotEmpty) {
      return message;
    }

    final errors = json['errors'];

    if (errors is Map && errors.isNotEmpty) {
      final value = errors.values.first;

      if (value is List && value.isNotEmpty) {
        return value.first.toString();
      }

      if (value != null) return value.toString();
    }

    return fallback;
  }

  void _logResponse(
      String action,
      http.Response response, {
        bool includeBody = false,
      }) {
    if (!kDebugMode) return;

    debugPrint('========== HODI $action ==========');
    debugPrint('STATUS: ${response.statusCode}');
    debugPrint('REASON: ${response.reasonPhrase}');

    if (includeBody) {
      final value = utf8.decode(
        response.bodyBytes,
        allowMalformed: true,
      );

      const chunk = 700;

      for (int i = 0; i < value.length; i += chunk) {
        final end = i + chunk > value.length
            ? value.length
            : i + chunk;

        debugPrint(
          'BODY [$i-$end]: ${value.substring(i, end)}',
        );
      }
    }

    debugPrint('========== END $action ==========');
  }

  // ========================================================
  // CACHE
  // ========================================================

  Future<void> _cacheProfile(
      HodiUserProfile profile,
      ) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      Api.sessionKey(_cacheKey),
      jsonEncode(profile.toJson()),
    );
  }

  Future<HodiUserProfile?> _readCache() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(Api.sessionKey(_cacheKey));

    if (raw == null || raw.isEmpty) return null;

    try {
      final value = jsonDecode(raw);

      if (value is Map) {
        return HodiUserProfile.fromJson(
          Map<String, dynamic>.from(value),
        );
      }
    } catch (_) {}

    return null;
  }

  // ========================================================
  // CLEAR PERSISTED SESSION
  // ========================================================

  Future<void> _clearStoredSession() async {
    final prefs = await SharedPreferences.getInstance();

    for (final key in [
      _cacheKey,
      'token',
      'access_token',
      'refresh_token',
      'active_event',
      'name',
      'full_name',
      'customer_name',
      'email',
      'phone',
      'phone_number',
      'mobile',
      'account_status',
      'avatar_url',
    ]) {
      await prefs.remove(Api.sessionKey(key));
    }
  }

  // ========================================================
  // CRITICAL FIX:
  // WAIT FOR ROUTE TRANSITION TO COMPLETE
  // ========================================================

  Future<void> _finishSession() async {
    if (!mounted || _isLeaving) return;

    _isLeaving = true;

    // Capture AuthProvider before the screen is disposed.
    final auth = context.read<AuthProvider>();

    // Capture Navigator and this route before navigation.
    final navigator = Navigator.of(context);

    final route = ModalRoute.of(context);

    if (kDebugMode) {
      debugPrint('========== SESSION CLEANUP ==========');
      debugPrint('PROFILE: Preparing session cleanup');
    }

    // Clear storage without notifyListeners().
    try {
      await _clearStoredSession();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('STORAGE CLEANUP ERROR: $e');
      }
    }

    // Pop Profile ONCE.
    // No new landing screen, no notification overlay.
    if (navigator.mounted &&
        route != null &&
        route.isCurrent &&
        navigator.canPop()) {
      navigator.pop();

      if (kDebugMode) {
        debugPrint('PROFILE: Pop requested');
      }

      // IMPORTANT:
      // Wait until the reverse animation has finished
      // AND the route's overlay entries have been removed.
      await route.completed;
    
      if (kDebugMode) {
        debugPrint(
          'PROFILE: Route transition fully completed',
        );
      }
    } else if (navigator.mounted) {
      // Fallback when Profile is the root route.
      // Do not use a second MaterialApp.
      navigator.pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => const LoginView(),
        ),
      );

      if (route != null) {
        await route.completed;
      }
    }

    // ONLY NOW tell the app that authentication changed.
    // This avoids rebuilding the root widget during
    // the Profile route's reverse transition.
    try {
      await auth.clearLocalSession();

      if (kDebugMode) {
        debugPrint('PROFILE: Provider session cleared');
        debugPrint(
          '========== END SESSION CLEANUP ==========',
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('PROVIDER CLEANUP ERROR: $e');
      }
    }
  }

  // ========================================================
  // REDIRECT TO LOGIN
  // ========================================================

  void _redirectToLogin() {
    if (!mounted || _isLeaving) return;

    _isLeaving = true;

    final navigator = Navigator.of(context);

    navigator.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => const LoginView(),
      ),
    );
  }

  Future<void> _expiredSession() async {
    if (!mounted || _isLeaving) return;

    // Same safe route completion logic as logout.
    await _finishSession();
  }

  // ========================================================
  // LOAD PROFILE
  // ========================================================

  Future<void> _loadProfile() async {
    if (!mounted || _isLeaving) return;

    setState(() {
      isLoading = true;
      loadError = null;
    });

    try {
      var token = _sessionToken();

      if (token.isEmpty) {
        // Restore previously persisted token, if one
        // exists and provider startup has not loaded it.
        await context.read<AuthProvider>().loadToken();

        if (!mounted || _isLeaving) return;

        token = _sessionToken();
      }

      if (token.isEmpty) {
        _redirectToLogin();
        return;
      }

      final cached = await _readCache();

      if (!mounted || _isLeaving) return;

      if (cached != null) {
        setState(() {
          user = cached;
        });
      }

      final response = await http
          .post(
        Uri.parse(ProfileApi.getProfile),
        headers: _headers(token),
        body: jsonEncode({}),
      )
          .timeout(const Duration(seconds: 20));

      _logResponse(
        'PROFILE',
        response,
        includeBody: true,
      );

      if (!mounted || _isLeaving) return;

      if (response.statusCode == 401) {
        await _expiredSession();
        return;
      }

      final data = _decode(response);

      if (!_successful(response, data)) {
        setState(() {
          loadError = _message(
            data,
            'Unable to retrieve profile.',
          );
        });
        return;
      }

      final userData = data['user'];

      if (userData is! Map) {
        setState(() {
          loadError = 'Invalid profile response.';
        });
        return;
      }

      final profile = HodiUserProfile.fromJson(
        Map<String, dynamic>.from(userData),
      );

      if (!mounted || _isLeaving) return;

      setState(() {
        user = profile;
        loadError = null;
      });

      await _cacheProfile(profile);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('PROFILE ERROR: $e');
      }

      if (mounted && !_isLeaving) {
        setState(() {
          loadError = 'Unable to refresh profile.';
        });
      }
    } finally {
      if (mounted && !_isLeaving) {
        setState(() => isLoading = false);
      }
    }
  }

  // ========================================================
  // LOGOUT
  // ========================================================

  Future<void> _logout() async {
    if (isProcessing || _isLeaving) return;

    final confirmed = await _confirmAction(
      title: 'Log Out?',
      description: 'End your HODI session?',
      buttonText: 'Log Out',
    );

    if (!confirmed || !mounted) return;

    setState(() => isProcessing = true);

    try {
      final token = _sessionToken();

      if (token.isNotEmpty) {
        final response = await http
            .post(
          Uri.parse(ProfileApi.logout),
          headers: _headers(token),
          body: jsonEncode({}),
        )
            .timeout(const Duration(seconds: 20));

        _logResponse('LOGOUT', response);

        if (response.statusCode != 401 &&
            !_successful(response, _decode(response))) {
          _showMessage(
            _message(
              _decode(response),
              'Unable to log out.',
            ),
            error: true,
          );
          return;
        }
      }

      await _finishSession();
    } catch (e) {
      _showMessage(
        'Unable to log out. Please try again.',
        error: true,
      );
    } finally {
      if (mounted && !_isLeaving) {
        setState(() => isProcessing = false);
      }
    }
  }

  // ========================================================
  // DEACTIVATE / DELETE
  // ========================================================

  Future<void> _accountAction({
    required bool delete,
  }) async {
    if (isProcessing || _isLeaving) return;

    final token = _sessionToken();

    if (token.isEmpty) {
      _redirectToLogin();
      return;
    }

    final details = await _accountConfirmationSheet(
      delete: delete,
    );

    if (details == null || !mounted || _isLeaving) {
      return;
    }

    setState(() => isProcessing = true);

    final endpoint = delete
        ? ProfileApi.deleteAccount
        : ProfileApi.deactivateAccount;

    try {
      final payload = <String, dynamic>{
        'password': details['password'],
        'reason': details['reason'],
        if (delete) 'confirmation': 'DELETE',
      };

      final response = delete
          ? await http
          .delete(
        Uri.parse(endpoint),
        headers: _headers(token),
        body: jsonEncode(payload),
      )
          .timeout(const Duration(seconds: 20))
          : await http
          .post(
        Uri.parse(endpoint),
        headers: _headers(token),
        body: jsonEncode(payload),
      )
          .timeout(const Duration(seconds: 20));

      _logResponse(
        delete
            ? 'DELETE ACCOUNT'
            : 'DEACTIVATE ACCOUNT',
        response,
      );

      if (!mounted || _isLeaving) return;

      if (response.statusCode == 401) {
        await _expiredSession();
        return;
      }

      final result = _decode(response);

      if (!_successful(response, result)) {
        _showMessage(
          _message(
            result,
            delete
                ? 'Account deletion failed.'
                : 'Account deactivation failed.',
          ),
          error: true,
        );
        return;
      }

      final message = _message(
        result,
        delete
            ? 'Your account has been deleted successfully.'
            : 'Your account has been deactivated successfully.',
      );

      if (kDebugMode) {
        debugPrint('ACCOUNT SUCCESS: $message');
      }

      // Backend has already revoked the Sanctum token.
      // Do not call the logout API again.
      await _finishSession();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('ACCOUNT ACTION ERROR: $e');
      }

      _showMessage(
        'Unable to complete request. Please try again.',
        error: true,
      );
    } finally {
      if (mounted && !_isLeaving) {
        setState(() => isProcessing = false);
      }
    }
  }

  // ========================================================
  // ACCOUNT CONFIRMATION SHEET
  // ========================================================

  Future<Map<String, String>?> _accountConfirmationSheet({
    required bool delete,
  }) async {
    final passwordController = TextEditingController();
    final reasonController = TextEditingController();
    final confirmationController = TextEditingController();

    final key = GlobalKey<FormState>();
    bool obscure = true;

    final result =
    await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, update) {
            return Container(
              padding: EdgeInsets.fromLTRB(
                24,
                20,
                24,
                MediaQuery.of(sheetContext).viewInsets.bottom + 24,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  child: Form(
                    key: key,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        _sheetHandle(),
                        const SizedBox(height: 24),
                        Text(
                          delete
                              ? 'Delete Account'
                              : 'Deactivate Account',
                          style: const TextStyle(
                            fontSize: 22,
                            color: profileDark,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          delete
                              ? 'Confirm the deletion of your HODI account.'
                              : 'Your account will be deactivated and all sessions revoked.',
                          style: const TextStyle(
                            color: profileMuted,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 22),
                        TextFormField(
                          controller: passwordController,
                          obscureText: obscure,
                          validator: (value) =>
                          value == null || value.isEmpty
                              ? 'Password is required'
                              : null,
                          decoration: _fieldDecoration(
                            label: 'Current Password',
                            icon: Icons.lock_outline_rounded,
                          ).copyWith(
                            suffixIcon: IconButton(
                              onPressed: () {
                                update(() => obscure = !obscure);
                              },
                              icon: Icon(
                                obscure
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: reasonController,
                          maxLines: 2,
                          maxLength: 500,
                          decoration: _fieldDecoration(
                            label: 'Reason (Optional)',
                            icon: Icons.edit_note_rounded,
                          ),
                        ),
                        if (delete) ...[
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: confirmationController,
                            decoration: _fieldDecoration(
                              label: 'Type DELETE',
                              icon: Icons.warning_amber_rounded,
                            ),
                            validator: (value) =>
                            value?.trim() != 'DELETE'
                                ? 'Type DELETE to confirm'
                                : null,
                          ),
                        ],
                        const SizedBox(height: 22),
                        _primaryButton(
                          delete
                              ? 'Delete My Account'
                              : 'Deactivate Account',
                              () {
                            if (!key.currentState!.validate()) {
                              return;
                            }

                            Navigator.of(sheetContext).pop({
                              'password': passwordController.text,
                              'reason': reasonController.text.trim(),
                            });
                          },
                        ),
                        const SizedBox(height: 8),
                        Center(
                          child: TextButton(
                            onPressed: () =>
                                Navigator.of(sheetContext).pop(),
                            child: const Text('Cancel'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    passwordController.dispose();
    reasonController.dispose();
    confirmationController.dispose();

    return result;
  }

  // ========================================================
  // EDIT PROFILE
  // ========================================================

  Future<void> _confirmEmail() async {
    final auth = context.read<AuthProvider>();
    final email = TextEditingController();
    final otp = TextEditingController();
    String? challenge;
    String message = 'Enter the email already registered on this account.';
    bool busy = false;
    await showDialog<void>(context: context, builder: (dialogContext) => StatefulBuilder(builder: (ctx, update) => AlertDialog(
      title: const Text('Enable email sign-in'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller:email, enabled:challenge==null&&!busy,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Registered email')),
        if(challenge!=null) TextField(controller:otp,enabled:!busy,keyboardType:TextInputType.number,maxLength:6,decoration:const InputDecoration(labelText:'Verification code')),
        Text(message),
      ]),
      actions: [TextButton(onPressed:busy?null:()=>Navigator.pop(dialogContext),child:const Text('Close')),TextButton(onPressed:busy?null:() async {
        update(()=>busy=true);
        final result=await auth.passwordless(challenge==null?'contact/request':'contact/verify',challenge==null?{'identifier':email.text.trim()}:{'challenge_id':challenge,'otp':otp.text.trim()});
        if (!ctx.mounted) return;
        if (result['success']==true && challenge!=null) { Navigator.pop(dialogContext); return; }
        update(() { busy=false; if(result['success']==true) {challenge=result['challenge_id'] as String;message='Enter the code sent to your email.';} else {message=result['message']?.toString()??'Try again.';} });
      },child:Text(busy?'Please wait…':challenge==null?'Send code':'Confirm'))],
    )));
    email.dispose(); otp.dispose();
  }

  Future<void> _editProfile() async {
    if (isProcessing || _isLeaving) return;

    final first = TextEditingController(text: user.firstName);
    final middle = TextEditingController(text: user.middleName);
    final last = TextEditingController(text: user.lastName);
    final dob = TextEditingController(text: user.dob);
    String gender = user.gender;
    final formKey = GlobalKey<FormState>();
    bool saving = false;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, update) {
            return Container(
              padding: EdgeInsets.fromLTRB(
                24,
                20,
                24,
                MediaQuery.of(sheetContext).viewInsets.bottom + 24,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(26),
                ),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _sheetHandle(),
                        const SizedBox(height: 20),
                        const Text(
                          'Edit Profile',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _inputField(first, 'First Name',
                            Icons.person_outline),
                        const SizedBox(height: 12),
                        _inputField(middle, 'Middle Name',
                            Icons.person_outline),
                        const SizedBox(height: 12),
                        _inputField(last, 'Last Name',
                            Icons.person_outline),
                        const SizedBox(height: 12),
                        _inputField(dob, 'Date of birth (YYYY-MM-DD)', Icons.calendar_today),
                        const SizedBox(height:12),
                        DropdownButtonFormField<String>(initialValue: ['M','F'].contains(gender)?gender:null, decoration:const InputDecoration(labelText:'Gender (optional)'), items:const [DropdownMenuItem(value:'M',child:Text('Male')),DropdownMenuItem(value:'F',child:Text('Female'))],onChanged:(value)=>update(()=>gender=value??'')),
                        const SizedBox(height: 20),
                        _primaryButton(
                          saving ? 'Saving...' : 'Save Changes',
                          saving
                              ? null
                              : () async {
                            update(() => saving = true);

                            final ok = await _saveProfile({
                              if(first.text.trim().isNotEmpty) 'first_name': first.text.trim(),
                              'middle_name': middle.text.trim(),
                              if(last.text.trim().isNotEmpty) 'last_name': last.text.trim(),
                              if(dob.text.trim().isNotEmpty) 'dob':dob.text.trim(),
                              if(gender.isNotEmpty) 'gender':gender,
                            });

                            if (!sheetContext.mounted) return;

                            if (ok) {
                              Navigator.of(sheetContext).pop();
                            } else {
                              update(() => saving = false);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    first.dispose();
    middle.dispose();
    last.dispose();
    dob.dispose();
  }

  Future<bool> _saveProfile(
      Map<String, dynamic> payload,
      ) async {
    final endpoint = ProfileApi.updateProfile;

    try {
      final token = _sessionToken();

      if (token.isEmpty) {
        _redirectToLogin();
        return false;
      }

      final response = await http
          .patch(
        Uri.parse(endpoint),
        headers: _headers(token),
        body: jsonEncode(payload),
      )
          .timeout(const Duration(seconds: 20));

      if (!mounted || _isLeaving) return false;

      if (response.statusCode == 401) {
        await _expiredSession();
        return false;
      }

      final result = _decode(response);

      if (!_successful(response, result)) {
        _showMessage(
          _message(result, 'Profile update failed.'),
          error: true,
        );
        return false;
      }

      await _loadProfile();

      _showMessage('Profile updated successfully.');

      return true;
    } catch (_) {
      _showMessage(
        'Unable to update profile.',
        error: true,
      );
      return false;
    }
  }

  // ========================================================
  // CHANGE PASSWORD
  // ========================================================

  Future<void> _changePassword() async {
    if (ProfileApi.changePassword == null) {
      _showMessage(
        'Change password API is not configured.',
        error: true,
      );
      return;
    }

    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    final key = GlobalKey<FormState>();
    bool saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, update) {
            return Container(
              padding: EdgeInsets.fromLTRB(
                24,
                20,
                24,
                MediaQuery.of(sheetContext).viewInsets.bottom + 24,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(26),
                ),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  child: Form(
                    key: key,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _sheetHandle(),
                        const SizedBox(height: 20),
                        const Text(
                          'Change Password',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _inputField(
                          current,
                          'Current Password',
                          Icons.lock_outline,
                          obscure: true,
                        ),
                        const SizedBox(height: 12),
                        _inputField(
                          next,
                          'New Password',
                          Icons.key_outlined,
                          obscure: true,
                        ),
                        const SizedBox(height: 12),
                        _inputField(
                          confirm,
                          'Confirm Password',
                          Icons.lock_reset_rounded,
                          obscure: true,
                        ),
                        const SizedBox(height: 20),
                        _primaryButton(
                          saving ? 'Updating...' : 'Update Password',
                          saving
                              ? null
                              : () async {
                            if (next.text.length < 8 ||
                                next.text != confirm.text ||
                                current.text.isEmpty) {
                              return;
                            }

                            update(() => saving = true);

                            final ok = await _updatePassword(
                              current.text,
                              next.text,
                              confirm.text,
                            );

                            if (!sheetContext.mounted) return;

                            if (ok) {
                              Navigator.of(sheetContext).pop();
                            } else {
                              update(() => saving = false);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    current.dispose();
    next.dispose();
    confirm.dispose();
  }

  Future<bool> _updatePassword(
      String current,
      String next,
      String confirmation,
      ) async {
    final endpoint = ProfileApi.changePassword;

    if (endpoint == null) return false;

    try {
      final token = _sessionToken();

      if (token.isEmpty) {
        _redirectToLogin();
        return false;
      }

      final response = await http
          .post(
        Uri.parse(endpoint),
        headers: _headers(token),
        body: jsonEncode({
          'current_password': current,
          'password': next,
          'password_confirmation': confirmation,
        }),
      )
          .timeout(const Duration(seconds: 20));

      if (!mounted || _isLeaving) return false;

      if (response.statusCode == 401) {
        await _expiredSession();
        return false;
      }

      final json = _decode(response);

      if (!_successful(response, json)) {
        _showMessage(
          _message(json, 'Password update failed.'),
          error: true,
        );
        return false;
      }

      _showMessage('Password changed successfully.');
      return true;
    } catch (_) {
      _showMessage(
        'Unable to change password.',
        error: true,
      );
      return false;
    }
  }

  // ========================================================
  // CONFIRM DIALOG
  // ========================================================

  Future<bool> _confirmAction({
    required String title,
    required String description,
    required String buttonText,
  }) async {
    return await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(title),
        content: Text(description),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: profileRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () =>
                Navigator.of(dialogContext).pop(true),
            child: Text(buttonText),
          ),
        ],
      ),
    ) ??
        false;
  }

  // ========================================================
  // MAIN UI
  // ========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 19,
            color: profileDark,
          ),
          onPressed: isProcessing
              ? null
              : () => Navigator.maybePop(context),
        ),
        title: const Text(
          'My Profile',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: profileDark,
          ),
        ),
        actions: [
          IconButton(onPressed:isProcessing?null:_confirmEmail,tooltip:'Enable email sign-in',icon:const Icon(Icons.mark_email_read_outlined,color:profileRed)),
          IconButton(
            onPressed:
            isLoading || isProcessing ? null : _loadProfile,
            icon: const Icon(
              Icons.refresh_rounded,
              color: profileMuted,
            ),
          ),
          IconButton(
            onPressed: isProcessing ? null : _editProfile,
            icon: const Icon(
              Icons.edit_square,
              color: profileRed,
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _loadProfile,
            color: profileRed,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                22,
                18,
                22,
                40,
              ),
              children: [
                if (isLoading)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 15),
                    child: LinearProgressIndicator(
                      color: profileRed,
                      minHeight: 2,
                    ),
                  ),

                if (loadError != null)
                  _inlineMessage(loadError!),

                if (actionMessage != null)
                  _inlineMessage(
                    actionMessage!,
                    error: actionIsError,
                  ),

                _profileHeader(),

                const SizedBox(height: 28),

                _accountDetailsCard(),

                const SizedBox(height: 28),

                if (ReleaseFeatures.showPlanned || ProfileApi.changePassword != null ||
                    ReleaseFeatures.profileSecurity ||
                    ReleaseFeatures.profileNotifications ||
                    ReleaseFeatures.profileSupport) ...[
                  _sectionTitle('Account Settings'),
                  const SizedBox(height: 14),
                  if (ProfileApi.changePassword != null || ReleaseFeatures.showPlanned) ...[
                    _settingsTile(
                      Icons.lock_rounded,
                      'Password',
                      'Change your account password.',
                      const Color(0xFF246BFD),
                      const Color(0xFFEAF1FF),
                      ProfileApi.changePassword != null ? _changePassword : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (ReleaseFeatures.profileSecurity || ReleaseFeatures.showPlanned) ...[
                    _settingsTile(
                      Icons.security_rounded,
                      'Account Security',
                      'Manage your account security.',
                      const Color(0xFF8E44AD),
                      const Color(0xFFF4EAF8),
                      null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (ReleaseFeatures.profileNotifications || ReleaseFeatures.showPlanned) ...[
                    _settingsTile(
                      Icons.notifications_outlined,
                      'Notifications',
                      'Manage notification preferences.',
                      const Color(0xFFF39C12),
                      const Color(0xFFFFF5E6),
                      null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (ReleaseFeatures.profileSupport || ReleaseFeatures.showPlanned) ...[
                    _settingsTile(
                      Icons.support_agent_rounded,
                      'Help & Support',
                      'Get assistance with your account.',
                      const Color(0xFF16A085),
                      const Color(0xFFE8F8F4),
                      null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 16),
                ],

                _sectionTitle('Account Management'),

                const SizedBox(height: 14),

                _settingsTile(
                  Icons.pause_circle_outline_rounded,
                  'Deactivate Account',
                  'Temporarily disable your account.',
                  const Color(0xFFED8B23),
                  const Color(0xFFFFF4E7),
                      () => _accountAction(delete: false),
                ),

                const SizedBox(height: 12),

                _settingsTile(
                  Icons.delete_outline_rounded,
                  'Delete Account',
                  'Request account deletion.',
                  profileRed,
                  const Color(0xFFFFEEEE),
                      () => _accountAction(delete: true),
                ),

                const SizedBox(height: 28),

                OutlinedButton.icon(
                  onPressed: isProcessing ? null : _logout,
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Log Out'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: profileRed,
                    minimumSize:
                    const Size(double.infinity, 56),
                    side: const BorderSide(
                      color: Color(0xFFFFD2D0),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(17),
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                const Center(
                  child: Text(
                    'HODI App',
                    style: TextStyle(
                      fontSize: 12,
                      color: profileMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (isProcessing)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.35),
                child: const Center(
                  child: Card(
                    color: Colors.white,
                    child: Padding(
                      padding: EdgeInsets.all(26),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(
                            color: profileRed,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Processing...',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ========================================================
  // PROFILE HEADER
  // ========================================================

  Widget _profileHeader() {
    final initial = user.name.isNotEmpty
        ? user.name[0].toUpperCase()
        : 'H';

    final active = user.status == 'Active';

    return Column(
      children: [
        Stack(
          children: [
            Container(
              width: 110,
              height: 110,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFFEBEA),
                border: Border.all(
                  color: Colors.white,
                  width: 4,
                ),
              ),
              child: user.avatarUrl.isNotEmpty
                  ? Image.network(
                user.avatarUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    _avatarFallback(initial),
              )
                  : _avatarFallback(initial),
            ),
            Positioned(
              bottom: 2,
              right: 2,
              child: GestureDetector(
                onTap: _editProfile,
                child: Container(
                  width: 31,
                  height: 31,
                  decoration: const BoxDecoration(
                    color: profileRed,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.edit_rounded,
                    color: Colors.white,
                    size: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 17),
        Text(
          user.name,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            color: profileDark,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          [
            user.email,
            user.phone,
          ].where((v) => v.isNotEmpty).join('  |  '),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: profileMuted,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 13),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: active
                ? const Color(0xFFEDF9EF)
                : const Color(0xFFFFF4E7),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '${user.status} Account',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12,
              color: active
                  ? const Color(0xFF31B954)
                  : const Color(0xFFED8B23),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          user.accountType,
          style: const TextStyle(
            fontSize: 11,
            color: profileMuted,
          ),
        ),
      ],
    );
  }

  Widget _avatarFallback(String initial) {
    return Center(
      child: Text(
        initial,
        style: const TextStyle(
          color: profileRed,
          fontSize: 43,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  // ========================================================
  // ACCOUNT DETAILS
  // ========================================================

  Widget _accountDetailsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: profileBorder),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Account Details',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: profileDark,
            ),
          ),
          const SizedBox(height: 15),
          const Divider(color: profileBorder),
          const SizedBox(height: 15),
          _detailRow(
            Icons.person_outline,
            'Full Name',
            user.name,
          ),
          const SizedBox(height: 17),
          _detailRow(
            Icons.email_outlined,
            'Email Address',
            user.email.isEmpty
                ? 'Not provided'
                : user.email,
          ),
          const SizedBox(height: 17),
          _detailRow(
            Icons.phone_outlined,
            'Phone Number',
            user.phone.isEmpty
                ? 'Not provided'
                : user.phone,
          ),
          if (user.id != null) ...[
            const SizedBox(height: 17),
            _detailRow(
              Icons.badge_outlined,
              'Account ID',
              user.id.toString(),
            ),
          ],
          if (user.lastLoginAt.isNotEmpty) ...[
            const SizedBox(height: 17),
            _detailRow(
              Icons.history_rounded,
              'Last Login',
              user.lastLoginAt,
            ),
          ],
        ],
      ),
    );
  }

  Widget _detailRow(
      IconData icon,
      String title,
      String value,
      ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: profileMuted, size: 19),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: profileMuted,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  color: profileDark,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _settingsTile(
      IconData icon,
      String title,
      String subtitle,
      Color iconColor,
      Color background,
      VoidCallback? onTap,
      ) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: isProcessing ? null : onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border.all(color: profileBorder),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Container(
                width: 47,
                height: 47,
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        color: profileDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: profileMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap == null)
                const LockedFeatureBadge(size: 18)
              else
                const Icon(Icons.chevron_right_rounded, color: profileMuted),
            ],
          ),
        ),
      ),
    );
  }

  // ========================================================
  // UI HELPERS
  // ========================================================

  Widget _sectionTitle(String title) => Text(
    title,
    style: const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w800,
      color: profileDark,
    ),
  );

  Widget _sheetHandle() => Center(
    child: Container(
      width: 45,
      height: 5,
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        borderRadius: BorderRadius.circular(10),
      ),
    ),
  );

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
  }) =>
      InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: profileMuted),
        filled: true,
        fillColor: profileBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: profileBorder,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: profileBorder,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: profileRed,
          ),
        ),
      );

  Widget _inputField(
      TextEditingController controller,
      String label,
      IconData icon, {
        bool obscure = false,
      }) =>
      TextFormField(
        controller: controller,
        obscureText: obscure,
        decoration: _fieldDecoration(
          label: label,
          icon: icon,
        ),
      );

  Widget _primaryButton(
      String text,
      VoidCallback? onPressed,
      ) =>
      SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: profileRed,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(text),
        ),
      );
}
