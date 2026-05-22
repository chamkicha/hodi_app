import 'package:flutter/material.dart';
import 'models/tenant.dart';
import 'widgets/tenant_card.dart';

class TenantsListView extends StatefulWidget {
  const TenantsListView({super.key});

  @override
  State<TenantsListView> createState() => _TenantsListViewState();
}

class _TenantsListViewState extends State<TenantsListView> {
  String searchText = "";

  List<Tenant> tenants = [
    Tenant("1", "John Doe", "0712345678", "john@mail.com", "A1"),
    Tenant("2", "Jane Smith", "0756789012", "", null),
  ];

  List<Tenant> get filtered {
    if (searchText.isEmpty) return tenants;
    return tenants.where((t) {
      return t.fullName.toLowerCase().contains(searchText.toLowerCase()) ||
          t.phone.contains(searchText);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(

      body: Column(
        children: [
          searchBar(),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text("No Tenants Yet"))
                : ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final tenant = filtered[index];

                return GestureDetector(
                  onLongPress: () => showOptions(tenant),
                  child: TenantCard(tenant: tenant),
                );
              },
            ),
          ),
        ],
      ),

      // 🔥 FAB
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.red,
        onPressed: () {
          // TODO: add tenant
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
          hintText: "Search tenants...",
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  void showOptions(Tenant tenant) {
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
              // TODO: edit
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete, color: Colors.red),
            title: const Text("Delete"),
            onTap: () {
              Navigator.pop(context);
              setState(() {
                tenants.removeWhere((t) => t.id == tenant.id);
              });
            },
          ),
        ],
      ),
    );
  }
}