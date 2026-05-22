import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// --- YOUR MODULE PATHS ---
import 'hodi/hodi_property_module.dart';
import 'kadijanja/kadijanja_landing.dart';
import 'kadijanja/kadijanja_module.dart';

// --- PREMIUM DESIGN CONSTANTS ---
const Color kPrimaryRed = Color(0xFFE53935);
const Color kSecondaryBlack = Color(0xFF1A1C1E);
const Color kTertiaryWhite = Colors.white;
const Color kBackground = Color(0xFFF8F9FA);
const Color kAccentOrange = Color(0xFFF9A825);

class SuperAppLandingView extends StatefulWidget {
  final Function(ServiceType)? onServiceTap;
  const SuperAppLandingView({super.key, this.onServiceTap});

  @override
  State<SuperAppLandingView> createState() => _SuperAppLandingViewState();
}

class _SuperAppLandingViewState extends State<SuperAppLandingView> {
  bool appeared = false;

  @override
  void initState() {
    super.initState();
    // Maintain the appearance delay for the grid animation
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) setState(() => appeared = true);
    });
  }

  // --- RESTORED ORIGINAL LOGIC ---

  Future<void> handleKadijanjaNavigation(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("token");

    if (!mounted) return;

    // Check for existing token as per original requirement
    if (token != null && token.isNotEmpty) {
      // ✅ User logged in
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const KadijanjaModule(),
        ),
      );
    } else {
      // ❌ Not logged in
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const KadijanjaLandingPage(),
        ),
      );
    }
  }

  void _handleNavigation(ServiceType service) {
    switch (service) {
      case ServiceType.hodi:
      // Restored HODI Navigation
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const HodiPropertyModule(),
          ),
        );
        break;

      case ServiceType.kadijanja:
      // Restored token-check navigation
        handleKadijanjaNavigation(context);
        break;

      case ServiceType.hamanamimi:
      // Placeholder for Movers logic
        break;

      case ServiceType.marketplace:
      // Placeholder for Marketplace logic
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              _buildTopNav(),
              const SizedBox(height: 25),
              _buildHighlightCard(), // The "80% Done" Style Card
              const SizedBox(height: 35),
              const Text(
                "Digital Services",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: kSecondaryBlack,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 20),
              _buildServiceGrid(),
              const SizedBox(height: 120), // Spacer for Floating Bottom Bar
            ],
          ),
        ),
      ),
      extendBody: true, // Allows content to be visible behind the floating bar
      bottomNavigationBar: _buildFloatingBottomBar(),
    );
  }

  // --- UI COMPONENTS ---

  Widget _buildTopNav() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text("Welcome to", style: TextStyle(fontSize: 16, color: Colors.black54)),
            Text(
              "HODI Africa",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: kSecondaryBlack,
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: kTertiaryWhite,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
              )
            ],
          ),
          child: const Icon(Icons.notifications_none_rounded, color: kSecondaryBlack),
        ),
      ],
    );
  }

  Widget _buildHighlightCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kSecondaryBlack,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Great, your today's\nplan almost done",
                  style: TextStyle(color: kTertiaryWhite, fontSize: 16, height: 1.4),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kAccentOrange,
                    foregroundColor: kSecondaryBlack,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text("View Task", style: TextStyle(fontWeight: FontWeight.bold)),
                )
              ],
            ),
          ),
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                height: 75,
                width: 75,
                child: CircularProgressIndicator(
                  value: 0.8,
                  strokeWidth: 8,
                  backgroundColor: Colors.white.withOpacity(0.1),
                  valueColor: const AlwaysStoppedAnimation<Color>(kAccentOrange),
                ),
              ),
              const Text("80%", style: TextStyle(color: kTertiaryWhite, fontWeight: FontWeight.bold)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildServiceGrid() {
    final services = ServiceType.values;
    return GridView.builder(
      itemCount: services.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.85,
      ),
      itemBuilder: (context, index) {
        final service = services[index];
        return AnimatedOpacity(
          duration: const Duration(milliseconds: 600),
          opacity: appeared ? 1 : 0,
          child: GestureDetector(
            onTap: () => _handleNavigation(service),
            child: ServiceCard(service: service),
          ),
        );
      },
    );
  }

  Widget _buildFloatingBottomBar() {
    return Container(
      height: 70,
      margin: const EdgeInsets.only(left: 24, right: 24, bottom: 30),
      decoration: BoxDecoration(
        color: kTertiaryWhite,
        borderRadius: BorderRadius.circular(35),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          const Icon(Icons.grid_view_rounded, color: kSecondaryBlack),
          const Icon(Icons.calendar_today_outlined, color: Colors.grey),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: kPrimaryRed,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.add, color: kTertiaryWhite),
          ),
          const Icon(Icons.bar_chart_rounded, color: Colors.grey),
          const Icon(Icons.person_outline_rounded, color: Colors.grey),
        ],
      ),
    );
  }
}

// --- REFINED SERVICE CARD ---
class ServiceCard extends StatelessWidget {
  final ServiceType service;
  const ServiceCard({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kTertiaryWhite,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.black.withOpacity(0.03)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: kBackground,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(service.icon, color: kPrimaryRed, size: 28),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                service.name,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: kSecondaryBlack,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                service.subtitle,
                style: const TextStyle(
                  fontSize: 10,
                  color: Colors.grey,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// --- ENUM & EXTENSIONS ---
enum ServiceType {
  hodi,
  kadijanja,
  hamanamimi,
  marketplace,
}

extension ServiceTypeExt on ServiceType {
  String get name {
    switch (this) {
      case ServiceType.hodi: return "HODI";
      case ServiceType.kadijanja: return "KADIJANJA";
      case ServiceType.hamanamimi: return "HAMANAMIMI";
      case ServiceType.marketplace: return "MARKETPLACE";
    }
  }

  String get subtitle {
    switch (this) {
      case ServiceType.hodi: return "PROPERTY & RENTAL";
      case ServiceType.kadijanja: return "EVENT CARDS";
      case ServiceType.hamanamimi: return "MOVERS";
      case ServiceType.marketplace: return "BUY & SELL";
    }
  }

  IconData get icon {
    switch (this) {
      case ServiceType.hodi: return Icons.apartment_rounded;
      case ServiceType.kadijanja: return Icons.qr_code_scanner_rounded;
      case ServiceType.hamanamimi: return Icons.local_shipping_rounded;
      case ServiceType.marketplace: return Icons.storefront_rounded;
    }
  }
}