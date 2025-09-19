import 'package:flutter/material.dart';

class NotificationsScreen extends StatelessWidget {
  final Map<String, dynamic> pet;
  final String? petId;

  const NotificationsScreen({super.key, required this.pet, this.petId});

  @override
  Widget build(BuildContext context) {
    if (pet.isEmpty) {
      return Center(
        child: Text(
          "Please select a pet from the drawer to view notifications.",
          style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
          textAlign: TextAlign.center,
        ),
      );
    }

    final List<Map<String, String>> notifications = [
      {
        "title": "Health Check Alert",
        "message": "${pet['name']}'s heart rate is higher than usual.",
      },
      {
        "title": "Location Update",
        "message": "${pet['name']} has entered the safe zone.",
      },
      {
        "title": "Reminder",
        "message": "Time for ${pet['name']}'s vaccination tomorrow.",
      },
    ];

    return ListView.builder(
      itemCount: notifications.length,
      itemBuilder: (context, index) {
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ListTile(
            leading: const Icon(Icons.notifications, color: Colors.blue),
            title: Text(
              notifications[index]["title"]!,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(notifications[index]["message"]!),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {},
          ),
        );
      },
    );
  }
}
