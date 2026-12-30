import 'package:flutter/material.dart';
import '../models/unit.dart';
import 'status_badge.dart';

class UnitCard extends StatelessWidget {
  final Unit unit;

  const UnitCard({super.key, required this.unit});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6)
        ],
      ),
      child: Row(
        children: [
          statusIcon(),
          const SizedBox(width: 10),

          // INFO
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Unit ${unit.number}",
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                if (unit.status == UnitStatus.occupied)
                  Text(unit.tenantName ?? "-",
                      style:
                      const TextStyle(fontSize: 12, color: Colors.blue)),
              ],
            ),
          ),

          // RIGHT SIDE
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                "TZS ${unit.rentAmount}",
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              StatusBadge(
                label: unit.status.name,
                color: unit.status == UnitStatus.occupied
                    ? Colors.green
                    : Colors.orange,
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget statusIcon() {
    return CircleAvatar(
      backgroundColor: unit.status == UnitStatus.occupied
          ? Colors.green.withOpacity(0.2)
          : Colors.orange.withOpacity(0.2),
      child: Icon(
        unit.status == UnitStatus.occupied
            ? Icons.person
            : Icons.circle_outlined,
        color: unit.status == UnitStatus.occupied
            ? Colors.green
            : Colors.orange,
      ),
    );
  }
}