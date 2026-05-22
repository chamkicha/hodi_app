import 'package:flutter/material.dart';
import 'models/lease.dart';
import 'widgets/lease_card.dart';

class LeasesListView extends StatefulWidget {
  const LeasesListView({super.key});

  @override
  State<LeasesListView> createState() => _LeasesListViewState();
}

class _LeasesListViewState extends State<LeasesListView> {
  String searchText = "";

  List<Lease> leases = [
    Lease("1", "John Doe", "A1", DateTime.now(),
        DateTime.now().add(const Duration(days: 365)), 500000, LeaseStatus.active),
    Lease("2", "Jane Smith", "B2", DateTime.now(),
        DateTime.now().add(const Duration(days: 180)), 300000, LeaseStatus.inactive),
  ];

  List<Lease> get filtered {
    if (searchText.isEmpty) return leases;
    return leases
        .where((l) =>
        l.tenantName.toLowerCase().contains(searchText.toLowerCase()))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(

      body: Column(
        children: [
          searchBar(),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text("No Leases Yet"))
                : ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final lease = filtered[index];

                return GestureDetector(
                  onLongPress: () => showOptions(lease),
                  child: LeaseCard(lease: lease),
                );
              },
            ),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.red,
        onPressed: () {
          // TODO: create lease
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget searchBar() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: TextField(
        onChanged: (val) => setState(() => searchText = val),
        decoration: InputDecoration(
          hintText: "Search leases...",
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  void showOptions(Lease lease) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.edit),
            title: const Text("Edit"),
            onTap: () {
              Navigator.pop(context);
              // TODO
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete, color: Colors.red),
            title: const Text("Delete"),
            onTap: () {
              Navigator.pop(context);
              setState(() {
                leases.removeWhere((l) => l.id == lease.id);
              });
            },
          ),
        ],
      ),
    );
  }
}