import 'package:flutter/material.dart';

const Color kPrimaryRed = Color(0xFFE53935);
const Color kSecondaryBlack = Color(0xFF1A1C1E);
const Color kTertiaryWhite = Colors.white;
const Color kBackground = Color(0xFFF8F9FA);
const Color kAccentOrange = Color(0xFFF9A825);

class RemindersView extends StatefulWidget {
  const RemindersView({super.key});

  @override
  State<RemindersView> createState() => _RemindersViewState();
}

class _RemindersViewState extends State<RemindersView> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<String> _alphabet = List.generate(26, (i) => String.fromCharCode(65 + i));

  final List<Map<String, dynamic>> _allGuests = [
    {"name": "Anna Peter", "status": "Generated", "pledge": "Naahidi 300k", "time": "1h ago"},
    {"name": "Bakari Issa", "status": "Delivered", "pledge": "Pending", "time": "3h ago"},
    {"name": "Jane Doe", "status": "Read", "pledge": "Naahidi 300k", "time": "2h ago"},
    {"name": "Sarah K.", "status": "Sent", "pledge": "Naahidi zaidi ya 300k (600k)", "time": "1d ago"},
  ];

  List<Map<String, dynamic>> _filteredGuests = [];

  @override
  void initState() {
    _filteredGuests = _allGuests;
    super.initState();
  }

  void _scrollToLetter(String letter) {
    int index = _filteredGuests.indexWhere((g) => g["name"].toUpperCase().startsWith(letter));
    if (index != -1) {
      _scrollController.animateTo(
        index * 88.0,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      body: Stack(
        children: [
          Column(
            children: [
              _buildHeader(),
              _buildSearchSection(),
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 0, 40, 100),
                  itemCount: _filteredGuests.length,
                  itemBuilder: (context, index) => ReminderCard(
                    index: index + 1, // Added Index Number
                    guest: _filteredGuests[index],
                  ),
                ),
              ),
            ],
          ),
          _buildAlphaIndexer(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 20),
      decoration: const BoxDecoration(
        color: kSecondaryBlack,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Reminders", style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: kTertiaryWhite)),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: kAccentOrange,
                foregroundColor: kSecondaryBlack,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: const Text("CONTRIBUTION REMINDER", style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchSection() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() {
          _filteredGuests = _allGuests.where((g) => g["name"].toLowerCase().contains(v.toLowerCase())).toList();
        }),
        decoration: InputDecoration(
          hintText: "Search guests...",
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          filled: true,
          fillColor: kTertiaryWhite,
          // FIX: Corrected syntax for contentPadding
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        ),
      ),
    );
  }

  Widget _buildAlphaIndexer() {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 100),
        width: 35,
        child: ListView.builder(
          itemCount: _alphabet.length,
          itemBuilder: (context, i) => GestureDetector(
            onTap: () => _scrollToLetter(_alphabet[i]),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3.0),
                child: Text(_alphabet[i], style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ReminderCard extends StatelessWidget {
  final int index;
  final Map<String, dynamic> guest;

  const ReminderCard({super.key, required this.index, required this.guest});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kTertiaryWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black.withOpacity(0.03)),
      ),
      child: Row(
        children: [
          // Index Number & Avatar
          Text("#$index", style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(guest["name"], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                Text(guest["pledge"], style: const TextStyle(color: kPrimaryRed, fontSize: 12)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _statusChip(guest["status"]),
              const SizedBox(height: 4),
              Text(guest["time"], style: const TextStyle(color: Colors.grey, fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusChip(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
      child: Text(status.toUpperCase(), style: const TextStyle(color: Colors.blue, fontSize: 9, fontWeight: FontWeight.bold)),
    );
  }
}