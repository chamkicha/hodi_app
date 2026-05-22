import 'package:flutter/material.dart';

// --- PREMIUM COLOR PALETTE ---
const Color kPremiumRed = Color(0xFFD32F2F);
const Color kClassicBlack = Color(0xFF1D1D1F);
const Color kSurfaceWhite = Colors.white;
const Color kPremiumBg = Color(0xFFF5F5F7); // Very light grey (Apple style)

class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kPremiumBg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Overview",
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: kClassicBlack,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 20),

            // MAIN HIGHLIGHT CARD
            _buildPrimaryCard("Credit Points", "1,200", Icons.stars_rounded),

            const SizedBox(height: 16),

            // SECONDARY METRICS GRID
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.1,
              children: const [
                PremiumSummaryCard(
                  title: "Guests",
                  value: "756",
                  icon: Icons.people_outline,
                ),
                PremiumSummaryCard(
                  title: "Total Pledge",
                  value: "12.0M",
                  subtitle: "TZS",
                  icon: Icons.account_balance_wallet_outlined,
                ),
                PremiumSummaryCard(
                  title: "Total Paid",
                  value: "5.6M",
                  subtitle: "TZS",
                  icon: Icons.check_circle_outline,
                  isHighlighted: true,
                ),
                PremiumSummaryCard(
                  title: "Pending",
                  value: "6.4M",
                  subtitle: "TZS",
                  icon: Icons.hourglass_empty_rounded,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Large Hero Card for "Classic" look
  Widget _buildPrimaryCard(String title, String value, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kClassicBlack, // Dark classic background
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title.toUpperCase(),
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
              Icon(icon, color: kPremiumRed, size: 28),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: kSurfaceWhite,
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class PremiumSummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final bool isHighlighted;

  const PremiumSummaryCard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    required this.icon,
    this.isHighlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kSurfaceWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black.withOpacity(0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: isHighlighted ? kPremiumRed : kClassicBlack, size: 24),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      color: kClassicBlack,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(width: 4),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}