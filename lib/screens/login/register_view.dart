
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../core/components/app_notification.dart';
import '../super_app_landing_view.dart';
import 'login_view.dart';
import 'otp_verification_view.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final TextEditingController firstNameController =
  TextEditingController();

  final TextEditingController lastNameController =
  TextEditingController();

  final TextEditingController emailController =
  TextEditingController();

  final TextEditingController phoneController =
  TextEditingController();

  final TextEditingController passwordController =
  TextEditingController();

  final TextEditingController confirmPasswordController =
  TextEditingController();

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isSubmitting = false;

  // Default values for optional fields.
  static const String _defaultFirstName = 'Guest';
  static const String _defaultLastName = 'User';
  static const String _defaultPhone = '';

  @override
  void dispose() {
    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();

    super.dispose();
  }

  // ==========================================================
  // REGISTER ACCOUNT
  // ==========================================================

  Future<void> handleRegister() async {
    if (_isSubmitting) return;

    final auth = context.read<AuthProvider>();

    if (auth.isLoading) return;

    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    // Use default first name if not provided.
    final String firstName =
    firstNameController.text.trim().isEmpty
        ? _defaultFirstName
        : firstNameController.text.trim();

    // Use default last name if not provided.
    final String lastName =
    lastNameController.text.trim().isEmpty
        ? _defaultLastName
        : lastNameController.text.trim();

    // Email is required.
    final String email = emailController.text.trim();

    // Phone number is optional.
    final String phone =
    phoneController.text.trim().isEmpty
        ? _defaultPhone
        : phoneController.text.trim().replaceAll(
      RegExp(r'[\s()-]'),
      '',
    );

    final String password = passwordController.text;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final result = await auth.register(
        firstName: firstName,
        lastName: lastName,
        email: email,
        phone: phone,
        password: password,
      );

      if (!mounted) return;

      // CASE 1: Registration successful.
      if (result['success'] == true) {
        AppNotification.show(
          context,
          message: result['message'] ??
              'Registration successful! Verification code sent.',
          type: AppNotificationType.success,
        );

        _navigateToVerification(
          email: email,
          phone: phone,
        );
      }

      // CASE 2: Account exists but requires activation.
      else if (result['status_code'] == 403 ||
          result['redirect_to'] == 'otp_verification') {
        AppNotification.show(
          context,
          message: result['message'] ??
              'Account requires activation. A new OTP has been sent.',
          type: AppNotificationType.warning,
        );

        _navigateToVerification(
          email: email,
          phone: phone,
        );
      }

      // CASE 3: Registration failed.
      else {
        AppNotification.show(
          context,
          message: result['message'] ??
              'An error occurred during sign up.',
          type: AppNotificationType.error,
        );
      }
    } catch (error) {
      if (!mounted) return;

      AppNotification.show(
        context,
        message:
        'Unable to complete registration. Please try again.',
        type: AppNotificationType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  // ==========================================================
  // OTP VERIFICATION NAVIGATION
  // ==========================================================

  void _navigateToVerification({
    required String email,
    required String phone,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OtpVerificationView(
          email: email,
          phone: phone,
        ),
      ),
    );
  }

  // ==========================================================
  // USER INTERFACE
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    final bool isLoading =
        auth.isLoading || _isSubmitting;

    return Scaffold(
      backgroundColor: kKadijanjaBlack,
      body: Stack(
        children: [
          // Background decoration.
          Positioned(
            top: -120,
            right: -120,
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
                    physics:
                    const ClampingScrollPhysics(),

                    keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior
                        .onDrag,

                    padding: const EdgeInsets.fromLTRB(
                      24,
                      80,
                      24,
                      20,
                    ),

                    child: AutofillGroup(
                      child: Form(
                        key: _formKey,

                        child: Column(
                          mainAxisAlignment:
                          MainAxisAlignment.center,

                          crossAxisAlignment:
                          CrossAxisAlignment.stretch,

                          children: [
                            // ============================
                            // PAGE TITLE
                            // ============================

                            const Text(
                              'Create Account',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),

                            const SizedBox(height: 8),

                            Text(
                              'Get started with HODI App today',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white
                                    .withOpacity(0.5),
                                fontSize: 14,
                              ),
                            ),

                            const SizedBox(height: 35),

                            // ============================
                            // FIRST NAME - OPTIONAL
                            // ============================

                            TextFormField(
                              controller:
                              firstNameController,

                              enabled: !isLoading,

                              textCapitalization:
                              TextCapitalization.words,

                              textInputAction:
                              TextInputAction.next,

                              autofillHints: const [
                                AutofillHints.givenName,
                              ],

                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                              ),

                              cursorColor: Colors.white,

                              decoration:
                              _buildInputDecoration(
                                'First Name (Optional)',
                                Icons.person_outline_rounded,
                              ),

                              // Empty first name is allowed.
                            ),

                            const SizedBox(height: 16),

                            // ============================
                            // LAST NAME - OPTIONAL
                            // ============================

                            TextFormField(
                              controller:
                              lastNameController,

                              enabled: !isLoading,

                              textCapitalization:
                              TextCapitalization.words,

                              textInputAction:
                              TextInputAction.next,

                              autofillHints: const [
                                AutofillHints.familyName,
                              ],

                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                              ),

                              cursorColor: Colors.white,

                              decoration:
                              _buildInputDecoration(
                                'Last Name (Optional)',
                                Icons.person_outline_rounded,
                              ),

                              // Empty last name is allowed.
                            ),

                            const SizedBox(height: 16),

                            // ============================
                            // EMAIL ADDRESS - REQUIRED
                            // ============================

                            TextFormField(
                              controller: emailController,

                              enabled: !isLoading,

                              autovalidateMode:
                              AutovalidateMode
                                  .onUserInteraction,

                              keyboardType:
                              TextInputType.emailAddress,

                              textInputAction:
                              TextInputAction.next,

                              autofillHints: const [
                                AutofillHints.email,
                              ],

                              autocorrect: false,

                              enableSuggestions: false,

                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                              ),

                              cursorColor: Colors.white,

                              decoration:
                              _buildInputDecoration(
                                'Email Address',
                                Icons.email_outlined,
                              ),

                              validator: (value) {
                                final email =
                                    value?.trim() ?? '';

                                if (email.isEmpty) {
                                  return 'Enter your email address';
                                }

                                final emailPattern = RegExp(
                                  r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                                );

                                if (!emailPattern
                                    .hasMatch(email)) {
                                  return 'Enter a valid email address';
                                }

                                return null;
                              },
                            ),

                            const SizedBox(height: 16),

                            // ============================
                            // PHONE NUMBER - OPTIONAL
                            // ============================

                            TextFormField(
                              controller: phoneController,

                              enabled: !isLoading,

                              autovalidateMode:
                              AutovalidateMode
                                  .onUserInteraction,

                              keyboardType:
                              TextInputType.phone,

                              textInputAction:
                              TextInputAction.next,

                              autofillHints: const [
                                AutofillHints.telephoneNumber,
                              ],

                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                              ),

                              cursorColor: Colors.white,

                              decoration:
                              _buildInputDecoration(
                                'Phone Number (Optional)',
                                Icons.phone_android_rounded,
                              ),

                              validator: (value) {
                                final phone =
                                    value?.trim() ?? '';

                                // Allow registration without
                                // providing a phone number.
                                if (phone.isEmpty) {
                                  return null;
                                }

                                final normalizedPhone =
                                phone.replaceAll(
                                  RegExp(r'[\s()-]'),
                                  '',
                                );

                                final phonePattern =
                                RegExp(
                                  r'^\+?[0-9]{7,15}$',
                                );

                                if (!phonePattern.hasMatch(
                                  normalizedPhone,
                                )) {
                                  return 'Enter a valid phone number';
                                }

                                return null;
                              },
                            ),

                            const SizedBox(height: 16),

                            // ============================
                            // PASSWORD - REQUIRED
                            // ============================

                            TextFormField(
                              controller:
                              passwordController,

                              enabled: !isLoading,

                              autovalidateMode:
                              AutovalidateMode
                                  .onUserInteraction,

                              obscureText: _obscurePassword,

                              textInputAction:
                              TextInputAction.next,

                              autofillHints: const [
                                AutofillHints.newPassword,
                              ],

                              autocorrect: false,

                              enableSuggestions: false,

                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                              ),

                              cursorColor: Colors.white,

                              decoration:
                              _buildInputDecoration(
                                'Password',

                                Icons.lock_outline_rounded,

                                suffixIcon: IconButton(
                                  tooltip: _obscurePassword
                                      ? 'Show password'
                                      : 'Hide password',

                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons
                                        .visibility_off_outlined
                                        : Icons
                                        .visibility_outlined,

                                    color: Colors.white
                                        .withOpacity(0.4),

                                    size: 20,
                                  ),

                                  onPressed: () {
                                    setState(() {
                                      _obscurePassword =
                                      !_obscurePassword;
                                    });
                                  },
                                ),
                              ),

                              validator: (value) {
                                if (value == null ||
                                    value.trim().isEmpty) {
                                  return 'Enter your password';
                                }

                                if (value.length < 6) {
                                  return 'Password must be at least 6 characters';
                                }

                                return null;
                              },
                            ),

                            const SizedBox(height: 16),

                            // ============================
                            // CONFIRM PASSWORD - REQUIRED
                            // ============================

                            TextFormField(
                              controller:
                              confirmPasswordController,

                              enabled: !isLoading,

                              autovalidateMode:
                              AutovalidateMode
                                  .onUserInteraction,

                              obscureText:
                              _obscureConfirmPassword,

                              textInputAction:
                              TextInputAction.done,

                              autocorrect: false,

                              enableSuggestions: false,

                              onFieldSubmitted: (_) {
                                if (!isLoading) {
                                  handleRegister();
                                }
                              },

                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                              ),

                              cursorColor: Colors.white,

                              decoration:
                              _buildInputDecoration(
                                'Confirm Password',

                                Icons.lock_reset_rounded,

                                suffixIcon: IconButton(
                                  tooltip:
                                  _obscureConfirmPassword
                                      ? 'Show password'
                                      : 'Hide password',

                                  icon: Icon(
                                    _obscureConfirmPassword
                                        ? Icons
                                        .visibility_off_outlined
                                        : Icons
                                        .visibility_outlined,

                                    color: Colors.white
                                        .withOpacity(0.4),

                                    size: 20,
                                  ),

                                  onPressed: () {
                                    setState(() {
                                      _obscureConfirmPassword =
                                      !_obscureConfirmPassword;
                                    });
                                  },
                                ),
                              ),

                              validator: (value) {
                                if (value == null ||
                                    value.isEmpty) {
                                  return 'Confirm your password';
                                }

                                if (value !=
                                    passwordController.text) {
                                  return 'Passwords do not match';
                                }

                                return null;
                              },
                            ),

                            const SizedBox(height: 18),

                            // ============================
                            // PRIVACY INFORMATION
                            // ============================

                            Container(
                              padding:
                              const EdgeInsets.all(12),

                              decoration: BoxDecoration(
                                color: Colors.white
                                    .withOpacity(0.04),

                                borderRadius:
                                BorderRadius.circular(12),

                                border: Border.all(
                                  color: Colors.white
                                      .withOpacity(0.08),
                                ),
                              ),

                              child: Row(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,

                                children: [
                                  Icon(
                                    Icons.privacy_tip_outlined,

                                    color: Colors.white
                                        .withOpacity(0.5),

                                    size: 18,
                                  ),

                                  const SizedBox(width: 10),

                                  Expanded(
                                    child: Text(
                                      'Your first name, last name '
                                          'and phone number are optional. '
                                          'You can create an account '
                                          'using your email address '
                                          'and password only.',

                                      style: TextStyle(
                                        color: Colors.white
                                            .withOpacity(0.6),

                                        fontSize: 12,

                                        height: 1.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 24),

                            // ============================
                            // REGISTER BUTTON
                            // ============================

                            ElevatedButton(
                              style:
                              ElevatedButton.styleFrom(
                                backgroundColor:
                                kKadijanjaRed,

                                foregroundColor:
                                Colors.white,

                                disabledBackgroundColor:
                                kKadijanjaRed
                                    .withOpacity(0.5),

                                disabledForegroundColor:
                                Colors.white,

                                minimumSize: const Size(
                                  double.infinity,
                                  56,
                                ),

                                shape:
                                RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(
                                    14,
                                  ),
                                ),

                                elevation: 0,
                              ),

                              onPressed: isLoading
                                  ? null
                                  : handleRegister,

                              child: AnimatedSwitcher(
                                duration: const Duration(
                                  milliseconds: 200,
                                ),

                                child: isLoading
                                    ? const SizedBox(
                                  key: ValueKey(
                                    'loading',
                                  ),

                                  height: 24,
                                  width: 24,

                                  child:
                                  CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.5,
                                  ),
                                )
                                    : const Text(
                                  'Register Account',

                                  key: ValueKey(
                                    'register',
                                  ),

                                  style: TextStyle(
                                    fontSize: 16,

                                    fontWeight:
                                    FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 24),

                            // ============================
                            // LOGIN LINK
                            // ============================

                            Wrap(
                              alignment:
                              WrapAlignment.center,

                              crossAxisAlignment:
                              WrapCrossAlignment.center,

                              children: [
                                Text(
                                  'Already have an account? ',

                                  style: TextStyle(
                                    color: Colors.white
                                        .withOpacity(0.4),

                                    fontSize: 14,
                                  ),
                                ),

                                GestureDetector(
                                  onTap: isLoading
                                      ? null
                                      : () {
                                    Navigator.pop(
                                      context,
                                    );
                                  },

                                  child: const Text(
                                    'Login',

                                    style: TextStyle(
                                      color: kKadijanjaRed,

                                      fontSize: 14,

                                      fontWeight:
                                      FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // ================================
                // BACK TO HOME BUTTON
                // ================================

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
                          color:
                          Colors.white.withOpacity(0.1),

                          width: 1,
                        ),
                      ),

                      child: IconButton(
                        icon: const Icon(
                          Icons.home_rounded,

                          color: Colors.white,

                          size: 22,
                        ),

                        tooltip: 'Back to Home',

                        onPressed: isLoading
                            ? null
                            : () {
                          Navigator.pushAndRemoveUntil(
                            context,

                            MaterialPageRoute(
                              builder: (_) =>
                              const SuperAppLandingView(),
                            ),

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

  // ==========================================================
  // GLOBAL INPUT DECORATION
  // ==========================================================

  InputDecoration _buildInputDecoration(
      String label,
      IconData icon, {
        Widget? suffixIcon,
      }) {
    return InputDecoration(
      labelText: label,

      labelStyle: TextStyle(
        color: Colors.white.withOpacity(0.4),

        fontSize: 14,
      ),

      floatingLabelStyle: const TextStyle(
        color: Colors.white,

        fontSize: 14,
      ),

      prefixIcon: Icon(
        icon,

        color: Colors.white.withOpacity(0.4),

        size: 22,
      ),

      suffixIcon: suffixIcon,

      fillColor: Colors.white.withOpacity(0.05),

      filled: true,

      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,

        vertical: 18,
      ),

      errorStyle: const TextStyle(
        color: kKadijanjaRed,

        fontWeight: FontWeight.w500,
      ),

      errorMaxLines: 2,

      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),

        borderSide: BorderSide(
          color: Colors.white.withOpacity(0.25),

          width: 1.2,
        ),
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),

        borderSide: const BorderSide(
          color: Colors.white,

          width: 1.5,
        ),
      ),

      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),

        borderSide: BorderSide(
          color: Colors.white.withOpacity(0.12),

          width: 1.2,
        ),
      ),

      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),

        borderSide: const BorderSide(
          color: kKadijanjaRed,

          width: 1.2,
        ),
      ),

      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),

        borderSide: const BorderSide(
          color: kKadijanjaRed,

          width: 1.5,
        ),
      ),
    );
  }
}
