import 'package:flutter/material.dart';
import '../models/tenant.dart';

class TenantCard extends StatelessWidget {
  final Tenant tenant;

  const TenantCard({super.key, required this.tenant});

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
          avatar(),
          const SizedBox(width: 10),

          // INFO
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tenant.fullName,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(tenant.phone,
                    style:
                    const TextStyle(fontSize: 12, color: Colors.grey)),

                if (tenant.email.isNotEmpty)
                  Text(tenant.email,
                      style:
                      const TextStyle(fontSize: 11, color: Colors.grey)),

                const SizedBox(height: 4),

                Text(
                  tenant.unitLabel ?? "Unassigned",
                  style: TextStyle(
                    fontSize: 11,
                    color: tenant.unitId != null
                        ? Colors.blue
                        : Colors.orange,
                  ),
                ),
              ],
            ),
          ),

          // STATUS
          statusBadge(),
        ],
      ),
    );
  }

  Widget avatar() {
    return CircleAvatar(
      backgroundColor: Colors.red.withOpacity(0.2),
      child: Text(
        getInitials(tenant.fullName),
        style: const TextStyle(color: Colors.red),
      ),
    );
  }

  Widget statusBadge() {
    bool assigned = tenant.unitId != null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: (assigned ? Colors.green : Colors.orange).withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        assigned ? "Assigned" : "Unassigned",
        style: TextStyle(
          fontSize: 10,
          color: assigned ? Colors.green : Colors.orange,
        ),
      ),
    );
  }

  String getInitials(String name) {
    List<String> parts = name.split(" ");
    String first = parts.isNotEmpty ? parts[0][0] : "";
    String last = parts.length > 1 ? parts.last[0] : "";
    return (first + last).toUpperCase();
  }
}