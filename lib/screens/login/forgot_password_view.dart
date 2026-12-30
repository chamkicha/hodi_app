import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../core/components/app_notification.dart';
import '../super_app_landing_view.dart';
import 'login_view.dart';

enum ForgotPasswordStep { inputIdentity, verifyOtp, setNewPassword }

class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key});

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  ForgotPasswordStep _currentStep = ForgotPasswordStep.inputIdentity;
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final TextEditingController identityController = TextEditingController();
  final TextEditingController otpController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();

  // State Trackers
  int _userId = 0;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // Resend Timer Tracking State
  Timer? _countdownTimer;
  int _secondsRemaining = 60;
  bool _canResend = false;

  @override
  void dispose() {
    _countdownTimer?.cancel();
    identityController.dispose();
    otpController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    setState(() {
      _secondsRemaining = 60;
      _canResend = false;
    });
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining == 0) {
        setState(() {
          _canResend = true;
          _countdownTimer?.cancel();
        });
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  // STEP 1: Request Reset Token via API Identity Check
  void handleIdentitySubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final result = await auth.forgotPassword(identityController.text.trim());

    if (!mounted) return;

    if (result['success'] == true) {
      AppNotification.show(
        context,
        message: result['message'] ?? "Verification OTP sent successfully.",
        type: AppNotificationType.success,
      );
      setState(() {
        _userId = result['data']['user_id'];
        _currentStep = ForgotPasswordStep.verifyOtp;
      });
      _startCountdown();
    } else {
      AppNotification.show(
        context,
        message: result['message'] ?? "Account matching identity information not found.",
        type: AppNotificationType.error,
      );
    }
  }

  // STEP 2 & 3 Combined Action Wrapper: Triggers Laravel's resetPassword Execution Entry
  void handlePasswordResetSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final result = await auth.resetPassword(
      userId: _userId,
      otp: otpController.text.trim(),
      password: passwordController.text.trim(),
    );

    if (!mounted) return;

    if (result['success'] == true) {
      AppNotification.show(
        context,
        message: "Password updated successfully. Please login with your new credentials.",
        type: AppNotificationType.success,
      );
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginView()),
            (route) => false,
      );
    } else {
      AppNotification.show(
        context,
        message: result['message'] ?? "Password update validation failed. Review token data.",
        type: AppNotificationType.error,
      );
    }
  }

  // Handles resend request routing calls
  void handleResendOtp() async {
    if (!_canResend) return;

    final auth = context.read<AuthProvider>();
    final result = await auth.forgotPassword(identityController.text.trim());

    if (!mounted) return;

    if (result['success'] == true) {
      AppNotification.show(
        context,
        message: "A fresh recovery code has been generated.",
        type: AppNotificationType.success,
      );
      _startCountdown();
    } else {
      AppNotification.show(
        context,
        message: result['message'] ?? "Failed to regenerate secure token.",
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
            bottom: -120,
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
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: _buildStepContent(auth),
                      ),
                    ),
                  ),
                ),

                // Floating App Home Navigation Button
                Positioned(
                  top: 12,
                  left: 16,
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withOpacity(0.1), width: 1),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.home_rounded, color: Colors.white, size: 22),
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

  Widget _buildStepContent(AuthProvider auth) {
    switch (_currentStep) {
      case ForgotPasswordStep.inputIdentity:
        return Column(
          key: const ValueKey(1),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text("Reset Password", textAlign: TextAlign.center, style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: Colors.white)),
            const SizedBox(height: 8),
            Text("Enter your email or phone number to find your account", textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 14)),
            const SizedBox(height: 40),
            TextFormField(
              controller: identityController,
              enabled: !auth.isLoading,
              style: const TextStyle(color: Colors.white, fontSize: 15),
              cursorColor: Colors.white,
              decoration: _buildInputDecoration("Email or Phone number", Icons.verified_user_outlined),
              validator: (value) => value == null || value.trim().isEmpty ? "Account identity reference required" : null,
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              style: _btnStyle(),
              onPressed: auth.isLoading ? null : handleIdentitySubmit,
              child: auth.isLoading ? _loadingIndicator() : const Text("Send Verification Code", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 24),
            _backToLoginLink(),
          ],
        );

      case ForgotPasswordStep.verifyOtp:
        return Column(
          key: const ValueKey(2),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text("Verify Code", textAlign: TextAlign.center, style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: Colors.white)),
            const SizedBox(height: 8),
            Text("Enter the 6-digit verification code sent to your phone line.", textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 14)),
            const SizedBox(height: 40),
            TextFormField(
              controller: otpController,
              enabled: !auth.isLoading,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white, fontSize: 18, letterSpacing: 8.0, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
              maxLength: 6,
              cursorColor: Colors.white,
              decoration: _buildInputDecoration("000000", Icons.lock_clock_outlined).copyWith(counterText: "", hintStyle: TextStyle(color: Colors.white.withOpacity(0.15), letterSpacing: 8.0)),
              validator: (value) => value == null || value.trim().length != 6 ? "Enter valid 6-digit confirmation key" : null,
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text("Didn't receive code? ", style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13)),
                _canResend
                    ? GestureDetector(onTap: auth.isLoading ? null : handleResendOtp, child: const Text("Resend Code", style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold, fontSize: 13, decoration: TextDecoration.underline)))
                    : Text("Resend in ${_secondsRemaining}s", style: const TextStyle(color: Colors.white30, fontWeight: FontWeight.bold, fontSize: 13)),
              ],
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              style: _btnStyle(),
              onPressed: () {
                if (_formKey.currentState!.validate()) {
                  setState(() => _currentStep = ForgotPasswordStep.setNewPassword);
                }
              },
              child: const Text("Verify Token", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 24),
            _cancelButton(),
          ],
        );

      case ForgotPasswordStep.setNewPassword:
        return Column(
          key: const ValueKey(3),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text("New Password", textAlign: TextAlign.center, style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: Colors.white)),
            const SizedBox(height: 8),
            Text("Create a secure, strong password for your profile workspace setup.", textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 14)),
            const SizedBox(height: 40),
            TextFormField(
              controller: passwordController,
              enabled: !auth.isLoading,
              obscureText: _obscurePassword,
              style: const TextStyle(color: Colors.white, fontSize: 15),
              cursorColor: Colors.white,
              decoration: _buildInputDecoration(
                "New Password",
                Icons.lock_outline_rounded,
                suffixIcon: IconButton(
                  icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: Colors.white.withOpacity(0.4), size: 20),
                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              validator: (value) => value == null || value.length < 6 ? "Password must be at least 6 characters" : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: confirmPasswordController,
              enabled: !auth.isLoading,
              obscureText: _obscureConfirmPassword,
              style: const TextStyle(color: Colors.white, fontSize: 15),
              cursorColor: Colors.white,
              decoration: _buildInputDecoration(
                "Confirm Password",
                Icons.lock_reset_rounded,
                suffixIcon: IconButton(
                  icon: Icon(_obscureConfirmPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: Colors.white.withOpacity(0.4), size: 20),
                  onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) return "Confirm your password choice";
                if (value != passwordController.text) return "Passwords do not match matching criteria";
                return null;
              },
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              style: _btnStyle(),
              onPressed: auth.isLoading ? null : handlePasswordResetSubmit,
              child: auth.isLoading ? _loadingIndicator() : const Text("Update Account Password", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 24),
            _cancelButton(),
          ],
        );
    }
  }

  // UI Helpers Shared Globally Across Variations
  ButtonStyle _btnStyle() {
    return ElevatedButton.styleFrom(backgroundColor: kKadijanjaRed, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 56), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 0);
  }

  Widget _loadingIndicator() {
    return const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5));
  }

  Widget _backToLoginLink() {
    return TextButton(
      style: TextButton.styleFrom(foregroundColor: Colors.white.withOpacity(0.5)),
      onPressed: () => Navigator.pop(context),
      child: const Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [Icon(Icons.arrow_back_ios_new_rounded, size: 12), SizedBox(width: 8), Text("Back to Login", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500))]),
    );
  }

  Widget _cancelButton() {
    return TextButton(
      style: TextButton.styleFrom(foregroundColor: Colors.white.withOpacity(0.4)),
      onPressed: () => setState(() => _currentStep = ForgotPasswordStep.inputIdentity),
      child: const Text("Cancel & Go Back", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
    );
  }

  InputDecoration _buildInputDecoration(String label, IconData icon, {Widget? suffixIcon}) {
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
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.white.withOpacity(0.25), width: 1.2)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Colors.white, width: 1.5)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kKadijanjaRed, width: 1.2)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kKadijanjaRed, width: 1.5)),
    );
  }
}