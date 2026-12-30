import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../super_app_landing_view.dart';

// --- SUB-VIEW MODULE COMPONENTS ---
import 'dashboard_view.dart';
import 'leases_list_view.dart';
import 'payments_list_view.dart';
import 'properties_list_view.dart';
import 'tenants_list_view.dart';
import 'units_list_view.dart';
import 'widgets/mwenyenyumba_access_gate.dart';
import 'widgets/mwenyenyumba_design.dart';

class HodiPropertyModule extends StatelessWidget {
  const HodiPropertyModule({super.key});

  @override
  Widget build(BuildContext context) => MwenyenyumbaAccessGate(
    builder: () => const _AuthorizedPropertyModule(
    ),
  );
}

class _AuthorizedPropertyModule extends StatefulWidget {
  const _AuthorizedPropertyModule();

  @override
  State<_AuthorizedPropertyModule> createState() => _HodiPropertyModuleState();
}

class _HodiPropertyModuleState extends State<_AuthorizedPropertyModule> {
  int selectedIndex = 0;
  String? selectedPropertyId;
  String? selectedUnitId;
  bool createUnitOnOpen = false;
  int navigationVersion = 0;

  void openUnits(String id, {bool create = false}) => setState(() {
    selectedPropertyId = id; createUnitOnOpen = create; selectedIndex = 2; navigationVersion++;
  });
  void openLeases(String id) => setState(() { selectedUnitId = id; selectedIndex = 4; navigationVersion++; });

  Widget _getPage(int index) {
    switch (index) {
      case 0:
        return DashboardView(onNavigate: select);
      case 1:
        return PropertiesListView(onOpenUnits: (id) => openUnits(id), onAddUnit: (id) => openUnits(id, create: true));
      case 2:
        return UnitsListView(key: ValueKey("units:$navigationVersion"), initialPropertyId: selectedPropertyId, createOnOpen: createUnitOnOpen, onOpenLeases: openLeases);
      case 3:
        return const TenantsListView();
      case 4:
        return LeasesListView(key: ValueKey("leases:$navigationVersion"), initialUnitId: selectedUnitId);
      case 5:
        return const PaymentsListView();
      default:
        return DashboardView(onNavigate: select);
    }
  }

  static const destinations = [
    (Icons.dashboard_outlined, Icons.dashboard_rounded, 'Home'),
    (Icons.home_work_outlined, Icons.home_work_rounded, 'Properties'),
    (Icons.apartment_rounded, Icons.apartment_rounded, 'Units'),
    (Icons.people_outline, Icons.people_rounded, 'Tenants'),
    (Icons.description_outlined, Icons.description_rounded, 'Leases'),
    (Icons.payments_outlined, Icons.payments_rounded, 'Payments'),
  ];
  void select(int index) => setState(() {
    selectedIndex = index;
    if (index == 2) { createUnitOnOpen = false; selectedPropertyId = null; navigationVersion++; }
    if (index == 4) { selectedUnitId = null; navigationVersion++; }
  });
  @override
  Widget build(BuildContext context) => Theme(data: mwenyenyumbaTheme(context),
    child: Builder(builder: (context) => LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 800 && constraints.maxHeight >= 600;
      final page = AnimatedSwitcher(duration: const Duration(milliseconds: 180), child: _getPage(selectedIndex));
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(tooltip: 'HODI Home', icon: const Icon(Icons.home_outlined, color: mwGreen),
            onPressed: () => Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const SuperAppLandingView()), (route) => false)),
          title: const Text('HODI Mwenyenyumba', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: mwGreen)),
          actions: [IconButton(tooltip: 'Sign out', onPressed: () => showLogoutDialog(context), icon: const Icon(Icons.logout_rounded, color: mwGreen))],
        ),
        body: wide ? Row(children: [
          NavigationRail(extended: constraints.maxWidth >= 1100, selectedIndex: selectedIndex, onDestinationSelected: select, indicatorColor: mwMint, backgroundColor: Colors.white,
            labelType: constraints.maxWidth >= 1100 ? NavigationRailLabelType.none : NavigationRailLabelType.all,
            destinations: [for (final item in destinations) NavigationRailDestination(icon: Icon(item.$1), selectedIcon: Icon(item.$2, color: mwGreen), label: Text(item.$3))]),
          const VerticalDivider(width: 1, color: mwLine), Expanded(child: page),
        ]) : page,
        bottomNavigationBar: wide ? null : NavigationBar(selectedIndex: selectedIndex, onDestinationSelected: select,
          labelBehavior: constraints.maxWidth < 360 ? NavigationDestinationLabelBehavior.onlyShowSelected : NavigationDestinationLabelBehavior.alwaysShow,
          destinations: [for (final item in destinations) NavigationDestination(icon: Icon(item.$1), selectedIcon: Icon(item.$2, color: mwGreen), label: item.$3)]),
      );
    })),
  );
  void showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
          "Sign Out",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        content: Text(
          "Are you sure you want to sign out?",
          style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "Cancel",
              style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context); // Close dialog overlay safely

              final auth = context.read<AuthProvider>();
              await auth.logout();

              if (!mounted) return;

              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const SuperAppLandingView()),
                    (route) => false,
              );
            },
            child: Text(
              "Sign Out",
              style: TextStyle(color: mwGreen, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}