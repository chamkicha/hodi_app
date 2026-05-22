import 'package:flutter/material.dart';
import '../models/lease.dart';

class LeaseCard extends StatelessWidget {
  final Lease lease;

  const LeaseCard({super.key, required this.lease});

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          headerRow(),
          const Divider(),
          detailsRow(),
        ],
      ),
    );
  }

  Widget headerRow() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(lease.tenantName,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text("Unit ${lease.unitNumber}",
                  style:
                  const TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
        ),

        statusBadge(),
      ],
    );
  }

  Widget detailsRow() {
    return Row(
      children: [
        infoItem("Start", formatDate(lease.startDate)),
        const SizedBox(width: 10),
        infoItem("End", formatDate(lease.endDate)),
        const Spacer(),

        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              "TZS ${lease.monthlyRent}",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const Text("/month",
                style: TextStyle(fontSize: 10, color: Colors.grey)),
          ],
        )
      ],
    );
  }

  Widget infoItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 10, color: Colors.grey)),
        Text(value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget statusBadge() {
    bool active = lease.status == LeaseStatus.active;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: (active ? Colors.green : Colors.red).withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        active ? "Active" : "Inactive",
        style: TextStyle(
          fontSize: 10,
          color: active ? Colors.green : Colors.red,
        ),
      ),
    );
  }

  String formatDate(DateTime date) {
    return "${date.day}/${date.month}/${date.year}";
  }
}