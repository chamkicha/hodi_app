import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../core/components/app_notification.dart';
import '../super_app_landing_view.dart';
import 'forgot_password_view.dart';
import 'otp_verification_view.dart'; // Ensure this package is explicitly imported!

const Color kKadijanjaRed = Color(0xFFE53935);
const Color kKadijanjaBlack = Color(0xFF0A0A0A);

class PasswordLoginView extends StatefulWidget {
  const PasswordLoginView({super.key});

  @override
  State<PasswordLoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<PasswordLoginView> {
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _obscurePassword = true;

  void handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();

    debugPrint("=========================================");
    debugPrint("🚀 DISPATCHING LOGIN REQUEST");

    debugPrint("=========================================");

    final result = await auth.login(
      usernameController.text.trim(),
      passwordController.text.trim(),
    );

    if (!mounted) return;

    // 🏆 CASE 1: Successful Auth Workspace Entry
    if (result['success'] == true) {
      debugPrint("✅ LOGIN SUCCESSFUL: Navigating to workspace module...");
      Navigator.of(context).pop(true);
    }
    // 🛡️ CASE 2: Account exists but requires active OTP Activation (HTTP 403)
    else if (result['status_code'] == 403 || result['redirect_to'] == 'otp_verification') {
      debugPrint("⚠️ ACCOUNT UNACTIVATED: Re-routing user to OTP activation screen...");

      AppNotification.show(
        context,
        message: result['message'] ?? "Account requires activation before access is granted.",
        type: AppNotificationType.warning,
      );

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OtpVerificationView(
            email: usernameController.text.trim(),
          ),
        ),
      );
    }
    // ❌ CASE 3: Standard Credentials Validation Failure
    else {
      debugPrint("❌ LOGIN FAILED: Aborting login session execution parameters.");
      AppNotification.show(
        context,
        message: result['message'] ?? "Invalid username or password. Please verify credentials.",
        type: AppNotificationType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: kKadijanjaBlack,
      body: Stack(
        children: [
          Positioned(
            top: -120,
            left: -120,
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: kKadijanjaRed.withOpacity(0.12),
              ),
            ),
          ),
          SafeArea(
            child: Stack(
              children: [
                Center(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(24, 60, 24, 20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            "HODI App",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "Login to access different HODI Services",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.5),
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          const SizedBox(height: 40),

                          TextFormField(
                            controller: usernameController,
                            enabled: !auth.isLoading,
                            autovalidateMode: AutovalidateMode.onUserInteraction,
                            style: const TextStyle(color: Colors.white, fontSize: 15),
                            cursorColor: Colors.white,
                            decoration: _buildInputDecoration(
                              label: "Username (email or phone no)",
                              icon: Icons.person_outline_rounded,
                            ),
                            validator: (value) =>
                            value == null || value.trim().isEmpty ? "Enter username" : null,
                          ),
                          const SizedBox(height: 18),

                          TextFormField(
                            controller: passwordController,
                            enabled: !auth.isLoading,
                            obscureText: _obscurePassword,
                            autovalidateMode: AutovalidateMode.onUserInteraction,
                            style: const TextStyle(color: Colors.white, fontSize: 15),
                            cursorColor: Colors.white,
                            decoration: _buildInputDecoration(
                              label: "Password",
                              icon: Icons.lock_outline_rounded,
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                  color: Colors.white.withOpacity(0.4),
                                  size: 20,
                                ),
                                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                              ),
                            ),
                            validator: (value) =>
                            value == null || value.trim().isEmpty ? "Enter password" : null,
                          ),
                          const SizedBox(height: 8),

                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: auth.isLoading
                                  ? null
                                  : () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const ForgotPasswordView()),
                                );
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white.withOpacity(0.5),
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                "Forgot Password?",
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: kKadijanjaRed,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: kKadijanjaRed.withOpacity(0.4),
                              minimumSize: const Size(double.infinity, 56),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              elevation: 0,
                            ),
                            onPressed: auth.isLoading ? null : handleLogin,
                            child: auth.isLoading
                                ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                            )
                                : const Text(
                              "Login to Account",
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(height: 24),

                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            runSpacing: 8,
                            children: [
                              Text(
                                "Don't have an account? ",
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 14),
                              ),
                              GestureDetector(
                                key: const Key('hodi-password-register'),
                                onTap: auth.isLoading
                                    ? null
                                    : () {
                                  Navigator.push<bool>(
                                    context,
                                    MaterialPageRoute<bool>(builder: (_) => const GuestOtpLoginView(registering: true)),
                                  ).then((_) {
                                    if (mounted && auth.isAuthenticated) Navigator.of(context).pop(true);
                                  });
                                },
                                child: const Text(
                                  "Register",
                                  style: TextStyle(color: kKadijanjaRed, fontSize: 14, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          TextButton(
                            key: const Key('hodi-password-guest'),
                            onPressed: auth.isLoading ? null : () async {
                              await Navigator.of(context).push<bool>(MaterialPageRoute<bool>(
                                builder: (_) => const GuestOtpLoginView(),
                              ));
                              if (mounted && auth.isAuthenticated) Navigator.of(context).pop(true);
                            },
                            child: const Text('Continue as guest', style: TextStyle(color: kKadijanjaRed)),
                          ),
                          const SizedBox(height: 16),

                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white.withOpacity(0.3),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: auth.isLoading ? null : () => Navigator.pop(context),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(Icons.arrow_back_ios_new_rounded, size: 12),
                                SizedBox(width: 8),
                                Text("Back", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                Positioned(
                  top: 12,
                  left: 16,
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withOpacity(0.1),
                          width: 1,
                        ),
                      ),
                      child: IconButton(
                        icon: const Icon(
                          Icons.home_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                        tooltip: "Back to Home",
                        onPressed: () {
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(builder: (_) => const SuperAppLandingView()),
                                (route) => false,
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _buildInputDecoration({required String label, required IconData icon, Widget? suffixIcon}) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 14),
      floatingLabelStyle: const TextStyle(color: Colors.white, fontSize: 14),
      prefixIcon: Icon(icon, color: Colors.white.withOpacity(0.4), size: 22),
      suffixIcon: suffixIcon,
      fillColor: Colors.white.withOpacity(0.05),
      filled: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      errorStyle: const TextStyle(color: kKadijanjaRed, fontWeight: FontWeight.w500),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.25), width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.white, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kKadijanjaRed, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kKadijanjaRed, width: 1.5),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.03)),
      ),
    );
  }
}

class LoginView extends PasswordLoginView {
  const LoginView({super.key});
}

class GuestOtpLoginView extends StatefulWidget {
  final bool registering;
  const GuestOtpLoginView({super.key, this.registering = false});
  @override
  State<GuestOtpLoginView> createState() => _PasswordlessLoginState();
}
class _PasswordlessLoginState extends State<GuestOtpLoginView> {
  final identifier = TextEditingController();
  final code = TextEditingController();
  final codeFocus = FocusNode();
  late bool registering = widget.registering;
  String? challenge;
  String message = '';
  DateTime? resendAt;
  Timer? _ticker;
  bool _submitting = false;

  int get remaining {
    final millis = resendAt?.difference(DateTime.now()).inMilliseconds ?? 0;
    final seconds = (millis / 1000).ceil();
    return seconds > 0 ? seconds : 0;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    identifier.dispose();
    code.dispose();
    codeFocus.dispose();
    super.dispose();
  }

  void resetChallenge() {
    _ticker?.cancel();
    setState(() {
      challenge = null;
      message = '';
      code.clear();
      resendAt = null;
    });
  }

  Future<void> submit({bool resend = false}) async {
    final auth = context.read<AuthProvider>();
    if (_submitting || auth.isLoading) return;
    final requesting = challenge == null || resend;
    if (requesting && identifier.text.trim().isEmpty) {
      setState(() => message = 'Enter your phone number or email.');
      return;
    }
    if (resend && resendAt != null && DateTime.now().isBefore(resendAt!)) return;
    if (!requesting && !RegExp(r'^[0-9]{6}$').hasMatch(code.text)) {
      setState(() => message = 'Enter the six-digit code.');
      return;
    }
    setState(() { _submitting = true; message = ''; });
    try {
      final result = await auth.passwordless(
        requesting ? 'request' : 'verify',
        requesting ? {'identifier': identifier.text.trim()}
          : {'challenge_id': challenge, 'otp': code.text},
      );
      if (!mounted) return;
      if (result['success'] != true) {
        setState(() => message = result['message']?.toString() ?? 'Try again.');
        return;
      }
      if (requesting) {
        if (result['challenge_id'] is! String) {
          setState(() => message = 'Invalid challenge response.');
          return;
        }
        setState(() {
          challenge = result['challenge_id'] as String;
          code.clear();
          resendAt = DateTime.now().add(const Duration(seconds: 60));
        });
        _ticker?.cancel();
        _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (!mounted || remaining == 0) timer.cancel();
          if (mounted) setState(() {});
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) codeFocus.requestFocus();
        });
      } else if (auth.isAuthenticated) {
        leave();
      } else {
        setState(() => message = 'Unable to establish your session. Try again.');
      }
    } catch (_) {
      if (mounted) setState(() => message = 'Unable to connect. Please try again.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void leave() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context, true);
    } else {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const SuperAppLandingView()));
    }
  }

  String get maskedIdentifier {
    final value = identifier.text.trim();
    final at = value.indexOf('@');
    if (at > 0) return '${value[0]}••••${value.substring(at)}';
    return value.length > 4 ? '•••• ${value.substring(value.length - 4)}' : 'your number';
  }

  Widget codeBoxes(bool busy) {
    return SizedBox(
      height: 56,
      child: Stack(children: [
        Positioned.fill(child: ExcludeSemantics(child: Row(
          children: List.generate(6, (index) {
            final active = codeFocus.hasFocus && index == code.text.length;
            final filled = index < code.text.length;
            return Expanded(child: Padding(
              padding: EdgeInsets.only(right: index == 5 ? 0 : 8),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFAFA),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: active ? kKadijanjaRed : const Color(0xFFE3E4E6), width: active ? 1.5 : 1),
                ),
                child: Text(filled ? code.text[index] : '', style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w600, color: Color(0xFF161719))),
              ),
            ));
          }),
        ))),
        Positioned.fill(child: TextField(
          key: const Key('hodi-otp-code'),
          controller: code,
          focusNode: codeFocus,
          enabled: !busy,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
          style: const TextStyle(color: Colors.transparent, fontSize: 20),
          cursorColor: Colors.transparent,
          decoration: const InputDecoration(border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false, contentPadding: EdgeInsets.zero),
          onChanged: (_) => setState(() {}),
          onTap: () => setState(() {}),
          onSubmitted: (_) { if (code.text.length == 6) submit(); },
        )),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().isLoading || _submitting;
    final verifying = challenge != null;
    final enabled = !busy && (verifying ? code.text.length == 6 : identifier.text.trim().isNotEmpty);
    return Theme(
      data: ThemeData.light().copyWith(colorScheme: ColorScheme.fromSeed(seedColor: kKadijanjaRed)),
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white, foregroundColor: const Color(0xFF161719),
          elevation: 0, scrolledUnderElevation: 0,
          leading: IconButton(tooltip: 'Back', icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
            onPressed: busy ? null : () { if (verifying) { resetChallenge(); } else { Navigator.maybePop(context); } }),
        ),
        body: SafeArea(child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(verifying ? 'Enter the code' : registering ? 'Register' : 'Continue as guest',
                  style: const TextStyle(color: Color(0xFF161719), fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
                const SizedBox(height: 10),
                Text(verifying ? 'Please enter the code sent to $maskedIdentifier.' : 'Enter your phone number or email to continue securely.',
                  style: const TextStyle(color: Color(0xFF66686C), fontSize: 15, height: 1.45)),
                const SizedBox(height: 28),
                if (verifying) codeBoxes(busy) else TextField(
                  key: const Key('hodi-otp-identifier'), controller: identifier, enabled: !busy,
                  keyboardType: TextInputType.emailAddress, textInputAction: TextInputAction.go,
                  autofillHints: const [AutofillHints.username],
                  onChanged: (_) => setState(() {}), onSubmitted: (_) => submit(),
                  decoration: InputDecoration(hintText: 'Phone number or email', filled: true, fillColor: const Color(0xFFFAFAFA),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE3E4E6))),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                ),
                if (message.isNotEmpty) ...[const SizedBox(height: 12), Text(message, style: const TextStyle(color: Color(0xFFB3261E), fontSize: 13))],
                const SizedBox(height: 22),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF161719), foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFFE7E7E7), disabledForegroundColor: const Color(0xFF777777),
                    minimumSize: const Size.fromHeight(52), shape: const StadiumBorder()),
                  onPressed: enabled ? () => submit() : null,
                  child: busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(verifying ? 'Verify and continue' : 'Continue', style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
                if (verifying) ...[
                  const SizedBox(height: 16),
                  Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    const Text("Didn't receive the code?", style: TextStyle(color: Color(0xFF66686C), fontSize: 13)),
                    TextButton(onPressed: busy || remaining > 0 ? null : () => submit(resend: true), child: Text(remaining > 0 ? 'Resend in ${remaining}s' : 'Resend')),
                  ]),
                  TextButton(onPressed: busy ? null : resetChallenge, child: const Text('Change phone or email')),
                ],
                const SizedBox(height: 20),
                const Divider(color: Color(0xFFE8E8E8)),
                Wrap(alignment: WrapAlignment.center, children: [
                  TextButton(onPressed: busy ? null : () async {
                    await Navigator.of(context).push<bool>(MaterialPageRoute<bool>(builder: (_) => const PasswordLoginView()));
                    if (mounted && context.read<AuthProvider>().isAuthenticated) leave();
                  }, child: const Text('Login', style: TextStyle(color: kKadijanjaRed, fontWeight: FontWeight.w600))),
                  TextButton(key: const Key('hodi-login-register'), onPressed: busy ? null : () {
                    resetChallenge();
                    setState(() => registering = !registering);
                  }, child: Text(registering ? 'Continue as guest' : 'Register', style: const TextStyle(color: kKadijanjaRed, fontWeight: FontWeight.w600))),
                ]),
              ]),
            ),
          ),
        )),
      ),
    );
  }
}
