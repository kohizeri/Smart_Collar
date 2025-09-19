import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

class HomeDashboard extends StatefulWidget {
  final Map<String, dynamic> pet;
  final String? petId;

  const HomeDashboard({super.key, required this.pet, this.petId});

  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard> {
  late DatabaseReference petRef;
  int bpm = 0;
  double temperature = 0.0;
  String activity = "Unknown";
  int totalSteps = 0;
  int restDuration = 0;

  @override
  void initState() {
    super.initState();

    if (widget.petId != null && widget.petId!.isNotEmpty) {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        petRef = FirebaseDatabase.instanceFor(
          app: Firebase.app(),
          databaseURL:
              "https://smartcollar-c69c1-default-rtdb.asia-southeast1.firebasedatabase.app/",
        ).ref("users/$uid/pets/${widget.petId}/collar_data");

        if (!kIsWeb) {
          petRef.onValue.listen((event) {
            final data = event.snapshot.value;
            if (data != null && data is Map<dynamic, dynamic> && mounted) {
              setState(() {
                bpm = data['BPM'] ?? 0;
                activity = data['Activity']?.toString() ?? "Unknown";

                // Steps
                if (data['Steps'] != null &&
                    data['Steps'] is Map<dynamic, dynamic>) {
                  final stepsMap = data['Steps'] as Map<dynamic, dynamic>;
                  final dailyValue = stepsMap['Daily'];
                  totalSteps = dailyValue is int
                      ? dailyValue
                      : int.tryParse(dailyValue.toString()) ?? 0;
                } else {
                  totalSteps = 0;
                }

                // Rest Duration
                final restValue = data['RestDuration'];
                restDuration = restValue is int
                    ? restValue
                    : int.tryParse(restValue.toString()) ?? 0;

                // Temperature
                final tempValue = data['Temperature'];
                temperature = tempValue is double
                    ? tempValue
                    : double.tryParse(tempValue.toString()) ?? 0.0;
              });
            }
          });
        } else {
          Future.doWhile(() async {
            if (!mounted) return false;
            final snapshot = await petRef.get();
            final data = snapshot.value;
            if (data != null && data is Map<dynamic, dynamic> && mounted) {
              setState(() {
                bpm = data['BPM'] ?? 0;
                activity = data['Activity']?.toString() ?? "Unknown";

                if (data['Steps'] != null &&
                    data['Steps'] is Map<dynamic, dynamic>) {
                  final stepsMap = data['Steps'] as Map<dynamic, dynamic>;
                  final dailyValue = stepsMap['Daily'];
                  totalSteps = dailyValue is int
                      ? dailyValue
                      : int.tryParse(dailyValue.toString()) ?? 0;
                } else {
                  totalSteps = 0;
                }

                final restValue = data['RestDuration'];
                restDuration = restValue is int
                    ? restValue
                    : int.tryParse(restValue.toString()) ?? 0;

                final tempValue = data['Temperature'];
                temperature = tempValue is double
                    ? tempValue
                    : double.tryParse(tempValue.toString()) ?? 0.0;
              });
            }
            await Future.delayed(const Duration(seconds: 2));
            return true;
          });
        }
      }
    }
  }

  String formatDuration(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    if (hours > 0) {
      return "${hours}h ${minutes}m ${seconds}s";
    } else if (minutes > 0) {
      return "${minutes}m ${seconds}s";
    } else {
      return "${seconds}s";
    }
  }

  Widget buildStatCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 4,
        color: color.withOpacity(0.1),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 36),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final petName = widget.pet['name'] ?? "No Pet Selected";
    final petImage =
        widget.pet['image'] ??
        'https://cdn-icons-png.flaticon.com/512/616/616408.png';

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Pet avatar + welcome
            Row(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundImage: NetworkImage(petImage),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    "Welcome Back, $petName!",
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.pink.shade800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              widget.pet.isEmpty
                  ? "Please select a pet from the drawer."
                  : "Here’s a quick overview of your pet’s health & activity:",
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),

            // Stats grid (2x2 layout)
            if (widget.pet.isNotEmpty) ...[
              Row(
                children: [
                  buildStatCard(
                    "Heart Rate",
                    "$bpm BPM",
                    Icons.favorite,
                    Colors.pink,
                  ),
                  const SizedBox(width: 12),
                  buildStatCard(
                    "Temperature",
                    "${temperature.toStringAsFixed(1)} °C",
                    Icons.thermostat,
                    Colors.orange,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  buildStatCard(
                    "Steps",
                    "$totalSteps",
                    Icons.directions_walk,
                    Colors.blue,
                  ),
                  const SizedBox(width: 12),
                  buildStatCard(
                    "Rest Duration",
                    formatDuration(restDuration),
                    Icons.bedtime,
                    Colors.green,
                  ),
                ],
              ),
            ],

            const SizedBox(height: 20),

            // Activity status card
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.monitor_heart, color: Colors.pink, size: 36),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        "Current Activity: $activity",
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
