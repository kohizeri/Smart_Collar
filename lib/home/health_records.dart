import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:fl_chart/fl_chart.dart';

class HealthRecordsPage extends StatefulWidget {
  final Map<String, dynamic> pet;
  final String? petId;

  const HealthRecordsPage({super.key, required this.pet, this.petId});

  @override
  State<HealthRecordsPage> createState() => _HealthRecordsPageState();
}

class _HealthRecordsPageState extends State<HealthRecordsPage> {
  late DatabaseReference collarRef;
  List<int> bpmHistory = [];
  List<double> tempHistory = [];
  String activityState = "Rest";

  @override
  void initState() {
    super.initState();

    if (widget.petId != null && widget.petId!.isNotEmpty) {
      final database = FirebaseDatabase.instanceFor(
        app: Firebase.app(),
        databaseURL:
            "https://smartcollar-c69c1-default-rtdb.asia-southeast1.firebasedatabase.app/",
      );

      const userId = "NQWbd2NC41XsqAB3uwUX7qKZK3Q2";

      collarRef = database.ref(
        "users/$userId/pets/${widget.petId}/collar_data",
      );

      collarRef.onValue.listen((event) {
        final data = event.snapshot.value;
        if (data != null && data is Map<dynamic, dynamic>) {
          // --- BPM History ---
          final bpmData = data['BPM_History'];
          List<int> newBpmHistory = [];

          if (bpmData != null) {
            if (bpmData is List<dynamic>) {
              newBpmHistory = bpmData
                  .map((e) => e is int ? e : int.tryParse(e.toString()) ?? 0)
                  .toList();
            } else if (bpmData is Map<dynamic, dynamic>) {
              bpmData.forEach((key, value) {
                newBpmHistory.add(int.tryParse(value.toString()) ?? 0);
              });
            }
          } else {
            final singleBpm = data['BPM'];
            if (singleBpm != null) {
              newBpmHistory.add(int.tryParse(singleBpm.toString()) ?? 0);
            }
          }

          if (newBpmHistory.length > 10) {
            newBpmHistory = newBpmHistory.sublist(newBpmHistory.length - 10);
          }

          // --- Temp History ---
          final tempData = data['Temp_History'];
          List<double> newTempHistory = [];

          if (tempData != null) {
            if (tempData is List<dynamic>) {
              newTempHistory = tempData
                  .map(
                    (e) =>
                        e is double ? e : double.tryParse(e.toString()) ?? 0.0,
                  )
                  .toList();
            } else if (tempData is Map<dynamic, dynamic>) {
              tempData.forEach((key, value) {
                newTempHistory.add(double.tryParse(value.toString()) ?? 0.0);
              });
            }
          } else {
            final singleTemp = data['Temp'];
            if (singleTemp != null) {
              newTempHistory.add(double.tryParse(singleTemp.toString()) ?? 0.0);
            }
          }

          if (newTempHistory.length > 10) {
            newTempHistory = newTempHistory.sublist(newTempHistory.length - 10);
          }

          // --- Activity ---
          final activity = data['Activity']?.toString() ?? "Rest";

          if (!mounted) return;
          setState(() {
            bpmHistory = newBpmHistory;
            tempHistory = newTempHistory;
            activityState = activity;
          });
        }
      });
    }
  }

  Widget buildBpmGraph() {
    return SizedBox(
      height: 200,
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: 200,
          titlesData: FlTitlesData(show: true),
          gridData: FlGridData(show: true),
          borderData: FlBorderData(show: true),
          lineBarsData: [
            LineChartBarData(
              spots: List.generate(
                bpmHistory.length,
                (index) =>
                    FlSpot(index.toDouble(), bpmHistory[index].toDouble()),
              ),
              isCurved: true,
              barWidth: 3,
              color: Colors.pink,
              dotData: FlDotData(show: true),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildTempGraph() {
    return SizedBox(
      height: 200,
      child: LineChart(
        LineChartData(
          minY: 0, // assuming min 20°C
          maxY: 150, // assuming max 50°C
          titlesData: FlTitlesData(show: true),
          gridData: FlGridData(show: true),
          borderData: FlBorderData(show: true),
          lineBarsData: [
            LineChartBarData(
              spots: List.generate(
                tempHistory.length,
                (index) =>
                    FlSpot(index.toDouble(), tempHistory[index].toDouble()),
              ),
              isCurved: true,
              barWidth: 3,
              color: Colors.orange,
              dotData: FlDotData(show: true),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final petName = widget.pet['name'] ?? "No Pet Selected";

    return Padding(
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Health Records for $petName",
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.pink,
              ),
            ),
            const SizedBox(height: 16),

            // Heart Rate Graph
            Text(
              "Heart Rate (Last 10 readings)",
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            buildBpmGraph(),
            const SizedBox(height: 24),

            // Temperature Graph
            Text(
              "Temperature (Last 10 readings)",
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            buildTempGraph(),
          ],
        ),
      ),
    );
  }
}
