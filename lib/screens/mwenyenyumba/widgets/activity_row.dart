import 'package:flutter/material.dart';

class ActivityItem {
  final String title;
  final String subtitle;
  final String time;
  final Color color;

  ActivityItem(this.title, this.subtitle, this.time, this.color);
}

class ActivityRow extends StatelessWidget {
  final ActivityItem item;

  const ActivityRow(this.item, {super.key});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: item.color.withOpacity(0.2),
        child: Icon(Icons.circle, color: item.color, size: 12),
      ),
      title: Text(item.title),
      subtitle: Text(item.subtitle),
      trailing: Text(item.time),
    );
  }
}