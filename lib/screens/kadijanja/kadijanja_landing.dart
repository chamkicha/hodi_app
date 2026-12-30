import 'package:flutter/material.dart';
import '../login/login_view.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../core/config/release_features.dart';
import '../../core/components/locked_feature_badge.dart';
import 'kadijanja_module.dart';

// --- COLORS FROM WEB PROJECT ---
const Color kKadijanjaRed = Color(0xFFE53935);
const Color kKadijanjaBlack = Color(0xFF0A0A0A);

class KadijanjaLandingPage extends StatelessWidget {
  const KadijanjaLandingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kKadijanjaBlack,
      body: Stack(
        children: [
          // Background Gradient to mimic the web's subtle red glow
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: kKadijanjaRed.withOpacity(0.15),
              ),
            ),
          ),

          // 🔥 HOME NAVIGATION ICON CONTROL
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 16,
            child: IconButton(
              icon: const Icon(Icons.home_rounded, color: Colors.white, size: 24),
              tooltip: "Return to Home",
              onPressed: () => Navigator.pop(context),
            ),
          ),

          SafeArea(
            child: LayoutBuilder(builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: ConstrainedBox(constraints: BoxConstraints(minHeight: (constraints.maxHeight - 40).clamp(0.0, double.infinity).toDouble()),
                child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 40),

                  // Brand Logo Section (Icon on top, Text below)
                  _buildLogo(),

                  const SizedBox(height: 10),

                  // "Smart eCard Platform" Badge
                  _buildBadge(),

                  const SizedBox(height: 24),

                  // Main Heading with a stylish subtitle on a new line
                  RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      children: [
                        const TextSpan(
                          text: "KADIJANJA\n",
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            height: 1.3,
                          ),
                        ),
                        TextSpan(
                          text: "— Digital Invitation Card Platform.",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w300, // Light and stylish weight
                            fontStyle: FontStyle.italic,  // Elegant italic touch
                            color: Colors.white.withOpacity(0.85), // Clean alpha opacity
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Description
                  Text(
                    "Create and send beautiful, personalized invitations via WhatsApp & SMS. Track RSVPs and contributions in real-time.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ACTION BUTTONS
                  _buildActionButtons(context),

                  const SizedBox(height: 20),
                ],
              ),
            ))),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // White Icon Container Box
        Container(
          width: 54,
          height: 54,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Image.asset(
            'assets/icon/kadijanja_icon.png',
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Icon(
                Icons.qr_code_2_rounded,
                color: kKadijanjaBlack,
                size: 32,
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        // Branding Text Rendered Right Below Icon
        const Text(
          "KADIJANJA",
          style: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.auto_awesome, color: Colors.white, size: 14),
          const SizedBox(width: 8),
          Text(
            "Smart eCard Platform",
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openLogin(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) {
      await Navigator.of(context).push<bool>(MaterialPageRoute<bool>(
        builder: (_) => const LoginView(),
      ));
    }
    if (!context.mounted || !auth.isAuthenticated) return;
    await Navigator.of(context).pushReplacement<void, void>(MaterialPageRoute<void>(
      builder: (_) => const KadijanjaModule(),
    ));
  }

  Future<void> _openGuest(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) {
      await Navigator.of(context).push<bool>(MaterialPageRoute<bool>(
        builder: (_) => const GuestOtpLoginView(),
      ));
    }
    if (!context.mounted || !auth.isAuthenticated) return;
    await Navigator.of(context).pushReplacement<void, void>(MaterialPageRoute<void>(
      builder: (_) => const KadijanjaModule(),
    ));
  }

  Widget _buildActionButtons(BuildContext context) {
    return Column(
      children: [
        // LOGIN BUTTON
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: kKadijanjaRed,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 0,
          ),
          key: const Key('kadijanja-entry-login'),
          onPressed: () => _openLogin(context),
          child: Text(
            'Login',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),

        const SizedBox(height: 12),

        // GUEST BUTTON
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 56),
            side: const BorderSide(color: Colors.white24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          key: const Key('kadijanja-entry-guest'),
          onPressed: () => _openGuest(context),
          child: const Text(
            'Continue as guest',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),

        if (ReleaseFeatures.kadijanjaHowItWorks || ReleaseFeatures.showPlanned) ...[
          const SizedBox(height: 20),
          TextButton(
            onPressed: null,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('How it works?', style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13)),
              const SizedBox(width: 6),
              const LockedFeatureBadge(size: 15),
            ]),
          ),
        ],
      ],
    );
  }
}