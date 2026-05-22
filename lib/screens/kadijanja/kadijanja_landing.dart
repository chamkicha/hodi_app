import 'package:flutter/material.dart';
import '../login/login_view.dart';

// --- COLORS FROM WEB PROJECT ---
const Color kKadijanjaRed = Color(0xFFE53935);
const Color kKadijanjaBlack = Color(0xFF0A0A0A); // Deep black from web hero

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

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 40),

                  // Brand Logo Section
                  _buildLogo(),

                  const SizedBox(height: 30),

                  // "Smart eCard Platform" Badge
                  _buildBadge(),

                  const Spacer(),

                  // Main Heading
                  const Text(
                    "Kadijanja — Digital Invitation Card Platform.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      height: 1.2,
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

                  const Spacer(),

                  // ACTION BUTTONS
                  _buildActionButtons(context),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Representing the icon from the web screenshots
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.qr_code_2_rounded, color: kKadijanjaBlack, size: 24),
        ),
        const SizedBox(width: 12),
        const Text(
          "Kadijanja",
          style: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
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
        children: const [
          Icon(Icons.auto_awesome, color: Colors.white, size: 14),
          SizedBox(width: 8),
          Text(
            "Smart eCard Platform",
            style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Column(
      children: [
        // REGISTER BUTTON (Primary Red)
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: kKadijanjaRed,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 0,
          ),
          onPressed: () {
            // TODO: Navigate to Register View
          },
          child: const Text(
            "Register Now",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),

        const SizedBox(height: 12),

        // LOGIN BUTTON (Outline/Transparent Style)
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 56),
            side: const BorderSide(color: Colors.white24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () {
            // PRESERVED LOGIN LOGIC
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LoginView()),
            );
          },
          child: const Text(
            "Login to Account",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),

        const SizedBox(height: 20),

        // Secondary Links mimicking web footer/header
        TextButton(
          onPressed: () {},
          child: Text(
            "How it works?",
            style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13),
          ),
        ),
      ],
    );
  }
}