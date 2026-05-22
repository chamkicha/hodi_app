import 'package:flutter/material.dart';
import 'widgets/activity_row.dart';
import 'widgets/summary_card.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    // 🔥 MOCK DATA (replace with API later)
    final properties = 5;
    final totalUnits = 20;
    final occupiedUnits = 14;
    final vacantUnits = totalUnits - occupiedUnits;

    final revenue = 2500000; // example

    double percentage = occupiedUnits / (totalUnits == 0 ? 1 : totalUnits);

    return Scaffold(

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            heroCard(revenue),
            const SizedBox(height: 20),
            summaryGrid(properties, totalUnits, occupiedUnits, vacantUnits),
            const SizedBox(height: 20),
            occupancySection(percentage, occupiedUnits, totalUnits),
            const SizedBox(height: 20),
            recentActivitySection(),
          ],
        ),
      ),
    );
  }

  // 🔥 HERO CARD
  Widget heroCard(int revenue) {
    return Container(
      height: 150,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE53935), Color(0xFFB71C1C)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          const Text(
            "Welcome back!",
            style: TextStyle(color: Colors.white70),
          ),
          Text(
            "TZS $revenue",
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const Text(
            "Monthly revenue from active leases",
            style: TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ],
      ),
    );
  }

  // 🔥 SUMMARY GRID
  Widget summaryGrid(int properties, int total, int occupied, int vacant) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      children: [
        SummaryCard(
          title: "Properties",
          value: "$properties",
          icon: Icons.business,
          color: Colors.red,
        ),
        SummaryCard(
          title: "Total Units",
          value: "$total",
          icon: Icons.apartment,
          color: Colors.blue,
        ),
        SummaryCard(
          title: "Occupied",
          value: "$occupied",
          icon: Icons.check_circle,
          color: Colors.green,
        ),
        SummaryCard(
          title: "Vacant",
          value: "$vacant",
          icon: Icons.circle_outlined,
          color: Colors.orange,
        ),
      ],
    );
  }

  // 🔥 OCCUPANCY
  Widget occupancySection(double percentage, int occupied, int total) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardStyle(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Occupancy Rate",
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),

          Row(
            children: [
              Text("${(percentage * 100).toInt()}% Occupied"),
              const Spacer(),
              Text("$occupied/$total units"),
            ],
          ),

          const SizedBox(height: 10),

          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: percentage,
              minHeight: 10,
              backgroundColor: Colors.grey.shade300,
              valueColor: AlwaysStoppedAnimation(
                percentage > 0.8
                    ? Colors.green
                    : percentage > 0.5
                    ? Colors.orange
                    : Colors.red,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 🔥 ACTIVITY
  Widget recentActivitySection() {
    final activities = [
      ActivityItem("New tenant added", "John Doe", "2 min", Colors.green),
      ActivityItem("Rent paid", "Unit A1", "10 min", Colors.blue),
      ActivityItem("Lease created", "Unit B2", "1 hr", Colors.orange),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardStyle(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Recent Activity",
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),

          ...activities.map((e) => ActivityRow(e)),
        ],
      ),
    );
  }

  BoxDecoration cardStyle() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          blurRadius: 6,
          color: Colors.black.withOpacity(0.05),
        )
      ],
    );
  }
}