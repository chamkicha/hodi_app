import 'package:flutter/material.dart';
import 'models/unit.dart';
import 'widgets/unit_card.dart';

class UnitsListView extends StatefulWidget {
  const UnitsListView({super.key});

  @override
  State<UnitsListView> createState() => _UnitsListViewState();
}

class _UnitsListViewState extends State<UnitsListView> {
  String searchText = "";

  List<Unit> units = [
    Unit("1", "A1", 500000, UnitStatus.occupied, "John Doe"),
    Unit("2", "B1", 300000, UnitStatus.vacant, null),
  ];

  List<Unit> get filtered {
    if (searchText.isEmpty) return units;
    return units
        .where((u) =>
        u.number.toLowerCase().contains(searchText.toLowerCase()))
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
                ? const Center(child: Text("No Units Yet"))
                : ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final unit = filtered[index];

                return GestureDetector(
                  onLongPress: () {
                    showOptions(unit);
                  },
                  child: UnitCard(unit: unit),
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
          // TODO: open form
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
          hintText: "Search units...",
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  void showOptions(Unit unit) {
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
                units.removeWhere((u) => u.id == unit.id);
              });
            },
          ),
        ],
      ),
    );
  }
}