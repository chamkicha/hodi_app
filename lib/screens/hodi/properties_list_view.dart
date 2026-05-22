import 'package:flutter/material.dart';
import 'package:hodi_app/screens/hodi/widgets/property_card.dart';

import 'models/api_property.dart';

class PropertiesListView extends StatefulWidget {
  const PropertiesListView({super.key});

  @override
  State<PropertiesListView> createState() => _PropertiesListViewState();
}

class _PropertiesListViewState extends State<PropertiesListView> {
  String searchText = "";
  String? toast;

  // 🔥 MOCK DATA (replace with API later)
  List<APIProperty> properties = [
    APIProperty("Apartment A", "Dar", "Ilala", "Ward 1", "apartment", 10),
    APIProperty("Villa B", "Arusha", "Arusha", "Ward 2", "villa", 5),
  ];

  List<APIProperty> get filtered {
    if (searchText.isEmpty) return properties;
    return properties.where((p) {
      return p.name.toLowerCase().contains(searchText.toLowerCase()) ||
          (p.region ?? "").toLowerCase().contains(searchText.toLowerCase()) ||
          (p.type ?? "").toLowerCase().contains(searchText.toLowerCase());
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(

      body: Stack(
        children: [
          Column(
            children: [
              searchBar(),
              Expanded(
                child: filtered.isEmpty
                    ? emptyState()
                    : ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    return PropertyCard(
                      property: filtered[index],
                      onView: () => showToastMsg("View"),
                      onEdit: () => showToastMsg("Edit"),
                      onDelete: () => showToastMsg("Delete"),
                    );
                  },
                ),
              ),
            ],
          ),

          // 🔥 Floating Button
          Positioned(
            bottom: 20,
            right: 20,
            child: FloatingActionButton(
              backgroundColor: Colors.red,
              onPressed: () => showToastMsg("Add Property"),
              child: const Icon(Icons.add),
            ),
          ),

          // 🔥 Toast
          if (toast != null)
            Positioned(
              bottom: 80,
              left: 20,
              right: 20,
              child: toastBanner(toast!),
            ),
        ],
      ),
    );
  }

  // 🔍 SEARCH BAR
  Widget searchBar() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: TextField(
        onChanged: (val) => setState(() => searchText = val),
        decoration: InputDecoration(
          hintText: "Search properties...",
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  // ❌ EMPTY STATE
  Widget emptyState() {
    return const Center(
      child: Text("No Properties Yet"),
    );
  }

  // 🔥 TOAST
  Widget toastBanner(String msg) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(msg, style: const TextStyle(color: Colors.white)),
    );
  }

  void showToastMsg(String msg) {
    setState(() => toast = msg);
    Future.delayed(const Duration(seconds: 2), () {
      setState(() => toast = null);
    });
  }
}