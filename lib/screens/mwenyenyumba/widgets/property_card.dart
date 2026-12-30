import 'package:flutter/material.dart';
import '../models/api_property.dart';

class PropertyCard extends StatelessWidget {
  final APIProperty property;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const PropertyCard({
    super.key,
    required this.property,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 🔥 HEADER
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.business,
                  color: Colors.red,
                ),
              ),

              const SizedBox(width: 10),

              // Name + Type
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      property.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),

                    if (property.type.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: getTypeColor(property.type)
                              .withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          property.type.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            color: getTypeColor(property.type),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Units
              Column(
                children: [
                  Text(
                    "${property.units}",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.red,
                    ),
                  ),
                  const Text(
                    "Units",
                    style: TextStyle(fontSize: 10, color: Colors.grey),
                  )
                ],
              )
            ],
          ),

          const SizedBox(height: 10),

          // 📍 LOCATION
          if (property.region.isNotEmpty)
            Row(
              children: [
                const Icon(Icons.location_on,
                    size: 14, color: Colors.red),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    "${property.region} / ${property.district} / ${property.ward}",
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

          const Divider(height: 20),

          // 🔥 ACTION BUTTONS
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              actionButton(
                icon: Icons.remove_red_eye,
                label: "View",
                color: Colors.blue,
                onTap: onView,
              ),
              actionButton(
                icon: Icons.edit,
                label: "Edit",
                color: Colors.orange,
                onTap: onEdit,
              ),
              actionButton(
                icon: Icons.delete,
                label: "Delete",
                color: Colors.red,
                onTap: onDelete,
              ),
            ],
          )
        ],
      ),
    );
  }

  // 🔥 ACTION BUTTON
  Widget actionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16, color: color),
      label: Text(
        label,
        style: TextStyle(color: color),
      ),
    );
  }

  // 🔥 TYPE COLOR
  Color getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case "apartment":
        return Colors.blue;
      case "bungalow":
        return Colors.green;
      case "villa":
        return Colors.deepPurple;
      case "duplex":
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }
}