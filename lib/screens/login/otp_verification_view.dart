import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../core/components/app_notification.dart'; // 🌐 Import global notification framework
import '../super_app_landing_view.dart';
import 'login_view.dart';

class OtpVerificationView extends StatefulWidget {
  final String email;
  final String? phone;

  const OtpVerificationView({
    super.key,
    required this.email,
    this.phone,
  });

  @override
  State<OtpVerificationView> createState() => _OtpVerificationViewState();
}

class _OtpVerificationViewState extends State<OtpVerificationView> {
  final TextEditingController otpController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  Timer? _countdownTimer;
  int _secondsRemaining = 60;
  bool _canResend = false;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    otpController.dispose();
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
        setState(() {
          _secondsRemaining--;
        });
      }
    });
  }

  void handleVerifyOtp() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();

    final result = await auth.verifyOtp(
      email: widget.email,
      otp: otpController.text.trim(),
    );

    if (!mounted) return;

    if (result['success'] == true) {
      // 🏆 Trigger Global Premium Success Notification Alert
      AppNotification.show(
        context,
        message: result['message'] ?? "Account successfully activated!",
        type: AppNotificationType.success,
      );

      Navigator.popUntil(context, (route) => route.isFirst);
    } else {
      // ❌ Trigger Global Premium Failure Notification Alert
      AppNotification.show(
        context,
        message: result['message'] ?? "The authentication code is invalid.",
        type: AppNotificationType.error,
      );
    }
  }

  void handleResendOtp() async {
    if (!_canResend) return;

    final auth = context.read<AuthProvider>();
    final result = await auth.resendOtp(email: widget.email);

    if (!mounted) return;

    if (result['success'] == true) {
      // ✨ SUCCESS FIX: Reset and empty code input field for the incoming fresh entry
      otpController.clear();

      // 🔄 Trigger Global Premium Alert for resend requests
      AppNotification.show(
        context,
        message: result['message'] ?? "A fresh activation code was generated.",
        type: AppNotificationType.success,
        customIcon: Icons.refresh_rounded,
      );
      _startCountdown();
    } else {
      // ❌ Trigger Global Premium Error Alert on resend issues
      AppNotification.show(
        context,
        message: result['message'] ?? "Failed to resend secure token.",
        type: AppNotificationType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    final String destinationText = widget.phone != null && widget.phone!.isNotEmpty
        ? "We've sent a 6-digit verification code to\n${widget.email} and ${widget.phone}"
        : "We've sent a 6-digit verification code to\n${widget.email}";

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
                          const Icon(Icons.mark_email_unread_outlined, size: 64, color: Colors.white),
                          const SizedBox(height: 24),
                          const Text(
                            "Verify Account",
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Colors.white),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            destinationText,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 14, height: 1.4),
                          ),
                          const SizedBox(height: 40),

                          TextFormField(
                            controller: otpController,
                            enabled: !auth.isLoading,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: Colors.white, fontSize: 18, letterSpacing: 8.0, fontWeight: FontWeight.bold),
                            textAlign: TextAlign.center,
                            maxLength: 6,
                            cursorColor: Colors.white,
                            decoration: InputDecoration(
                              hintText: "000000",
                              hintStyle: TextStyle(color: Colors.white.withOpacity(0.15), letterSpacing: 8.0),
                              counterText: "",
                              fillColor: Colors.white.withOpacity(0.05),
                              filled: true,
                              contentPadding: const EdgeInsets.symmetric(vertical: 20),
                              errorStyle: const TextStyle(color: kKadijanjaRed, fontWeight: FontWeight.w500),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.white.withOpacity(0.25), width: 1.2)),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Colors.white, width: 1.5)),
                              errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kKadijanjaRed, width: 1.2)),
                              focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kKadijanjaRed, width: 1.5)),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) return "Verification code is required";
                              if (value.trim().length != 6) return "Code must be exactly 6 digits";
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text("Didn't receive the code? ", style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13)),
                              _canResend
                                  ? GestureDetector(
                                onTap: auth.isLoading ? null : handleResendOtp,
                                child: const Text(
                                  "Resend Code",
                                  style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold, fontSize: 13, decoration: TextDecoration.underline),
                                ),
                              )
                                  : Text("Resend in ${_secondsRemaining}s", style: const TextStyle(color: Colors.white30, fontWeight: FontWeight.bold, fontSize: 13)),
                            ],
                          ),
                          const SizedBox(height: 30),

                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: kKadijanjaRed,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(double.infinity, 56),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              elevation: 0,
                            ),
                            onPressed: auth.isLoading ? null : handleVerifyOtp,
                            child: auth.isLoading
                                ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                                : const Text("Activate Account", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(height: 24),

                          TextButton(
                            style: TextButton.styleFrom(foregroundColor: Colors.white.withOpacity(0.4)),
                            onPressed: () => Navigator.pop(context),
                            child: const Text("Cancel & Go Back", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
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
}