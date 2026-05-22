import 'package:flutter/material.dart';
import 'package:hodi_app/screens/hodi/properties_list_view.dart';
import 'package:hodi_app/screens/hodi/tenants_list_view.dart';
import 'package:hodi_app/screens/hodi/units_list_view.dart';

import 'dashboard_view.dart';
import 'leases_list_view.dart';

class HodiPropertyModule extends StatefulWidget {
  const HodiPropertyModule({super.key});

  @override
  State<HodiPropertyModule> createState() => _HodiPropertyModuleState();
}

class _HodiPropertyModuleState extends State<HodiPropertyModule> {
  int selectedIndex = 0;

  final List<Widget> pages = const [
    DashboardView(),
    PropertiesListView(),
    UnitsListView(),
    TenantsListView(),
    LeasesListView(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("HODI"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              showLogoutDialog(context);
            },
          )
        ],
      ),
      body: pages[selectedIndex],

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        selectedItemColor: Colors.red,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          setState(() => selectedIndex = index);
        },
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.dashboard), label: "Dashboard"),
          BottomNavigationBarItem(
              icon: Icon(Icons.home_work), label: "Properties"),
          BottomNavigationBarItem(
              icon: Icon(Icons.apartment), label: "Units"),
          BottomNavigationBarItem(
              icon: Icon(Icons.people), label: "Tenants"),
          BottomNavigationBarItem(
              icon: Icon(Icons.assignment), label: "Leases"),
        ],
      ),
    );
  }

  void showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Sign Out"),
        content: const Text("Are you sure you want to sign out?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context); // go back to landing page
            },
            child: const Text("Sign Out", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}