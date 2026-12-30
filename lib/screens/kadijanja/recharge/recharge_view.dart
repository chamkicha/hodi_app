import 'package:flutter/material.dart';
import '../../../core/config/release_features.dart';

// --- THEME COLORS ---
const Color kPrimaryRed = Color(0xFFE53935);
const Color kSecondaryBlack = Color(0xFF1A1C1E);
const Color kTertiaryWhite = Colors.white;
const Color kBackground = Color(0xFFF8F9FA);
const Color kAccentOrange = Color(0xFFF9A825);

class RechargeView extends StatefulWidget {
  const RechargeView({super.key});

  @override
  State<RechargeView> createState() => _RechargeViewState();
}

class _RechargeViewState extends State<RechargeView> {
  String selectedAmount = "500";
  final TextEditingController _customAmountController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    if (!ReleaseFeatures.kadijanjaRecharge) {
      return const Scaffold(body: Center(child: Padding(padding: EdgeInsets.all(24), child: Column(
        mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.lock_outline, color: Colors.grey, size: 42),
          SizedBox(height: 12), Text('Wallet · Planned', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          SizedBox(height: 8), Text('Invitation card allocations are assigned by the Kadijanja administrator. In-app recharge is not available.', textAlign: TextAlign.center),
        ],
      ))));
    }
    return Scaffold(
      backgroundColor: kBackground,
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildWalletHeader(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Select Points Package",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: kSecondaryBlack,
                    ),
                  ),
                  const SizedBox(height: 12), // Reduced gap
                  _buildAmountGrid(),
                  const SizedBox(height: 0), // Reduced gap
                  const Text(
                    "Or Enter Custom Amount",
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 8), // Tightened gap to input
                  _buildCustomInputField(),
                  const SizedBox(height: 30), // Reduced gap to button
                  _buildProceedButton(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- PREMIUM WALLET HEADER ---
  Widget _buildWalletHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 30),
      decoration: const BoxDecoration(
        color: kSecondaryBlack,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        children: [
          const Text(
            "Current Balance",
            style: TextStyle(color: Colors.white60, fontSize: 13),
          ),
          const SizedBox(height: 4),
          const Text(
            "— Points",
            style: TextStyle(
              color: kTertiaryWhite,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.stars_rounded, color: kAccentOrange, size: 16),
                SizedBox(width: 6),
                Text(
                  "Premium Member",
                  style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- AMOUNT SELECTION TILES ---
  Widget _buildAmountGrid() {
    final amounts = ["100", "300", "500", "1000", "2500", "5000"];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: amounts.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.6,
      ),
      itemBuilder: (context, index) {
        bool isSelected = selectedAmount == amounts[index];
        return GestureDetector(
          onTap: () {
            setState(() {
              selectedAmount = amounts[index];
              _customAmountController.clear();
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: isSelected ? kPrimaryRed : kTertiaryWhite,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? kPrimaryRed : Colors.black.withOpacity(0.04),
              ),
              boxShadow: isSelected
                  ? [BoxShadow(color: kPrimaryRed.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 3))]
                  : [],
            ),
            child: Center(
              child: Text(
                "${amounts[index]} pts",
                style: TextStyle(
                  color: isSelected ? kTertiaryWhite : kSecondaryBlack,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // --- CUSTOM INPUT ---
  Widget _buildCustomInputField() {
    return TextField(
      controller: _customAmountController,
      keyboardType: TextInputType.number,
      onChanged: (val) {
        if (val.isNotEmpty) setState(() => selectedAmount = "");
      },
      decoration: InputDecoration(
        hintText: "Enter points manually...",
        hintStyle: const TextStyle(fontSize: 14, color: Colors.grey),
        prefixIcon: const Icon(Icons.edit_note_rounded, color: Colors.grey),
        filled: true,
        fillColor: kTertiaryWhite,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.black.withOpacity(0.04)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kPrimaryRed, width: 2),
        ),
      ),
    );
  }

  // --- PROCEED BUTTON ---
  Widget _buildProceedButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: null,
        style: ElevatedButton.styleFrom(
          backgroundColor: kSecondaryBlack,
          foregroundColor: kTertiaryWhite,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Text(
              "PROCEED TO PAYMENT",
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 0.8),
            ),
            SizedBox(width: 10),
            Icon(Icons.arrow_forward_ios_rounded, size: 14),
          ],
        ),
      ),
    );
  }
}