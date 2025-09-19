import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class GpsTrackingPage extends StatefulWidget {
  final Map<String, dynamic> pet;
  final String? petId;

  const GpsTrackingPage({super.key, required this.pet, this.petId});

  @override
  State<GpsTrackingPage> createState() => _GpsTrackingPageState();
}

class _GpsTrackingPageState extends State<GpsTrackingPage> {
  LatLng? currentLocation;
  late DatabaseReference gpsRef;

  // Vet locations fetched from OpenStreetMap
  List<LatLng> vetLocations = [];

  @override
  void initState() {
    super.initState();
    _setupGpsListener();
  }

  void _setupGpsListener() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null && widget.petId != null) {
      gpsRef = FirebaseDatabase.instanceFor(
        app: Firebase.app(),
        databaseURL:
            "https://smartcollar-c69c1-default-rtdb.asia-southeast1.firebasedatabase.app/",
      ).ref("users/$uid/pets/${widget.petId}/collar_data/GPS");

      gpsRef.onValue.listen((event) {
        final data = event.snapshot.value as Map?;
        if (data != null && mounted) {
          setState(() {
            final lat = double.tryParse(data['Latitude'].toString()) ?? 0.0;
            final lng = double.tryParse(data['Longitude'].toString()) ?? 0.0;
            currentLocation = LatLng(lat, lng);
          });
        }
      });
    }
  }

  // Fetch nearest veterinary clinics using Overpass API
  Future<void> _searchNearestVets() async {
    if (currentLocation == null) return;

    final lat = currentLocation!.latitude;
    final lng = currentLocation!.longitude;

    // Overpass API query: find nodes with "amenity=veterinary" within 3km radius
    final query =
        """
      [out:json];
      node(around:10000,$lat,$lng)[amenity=veterinary];
      out;
    """;

    final url = Uri.parse(
      "https://overpass-api.de/api/interpreter?data=${Uri.encodeComponent(query)}",
    );

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        List<LatLng> vets = [];
        if (data['elements'] != null) {
          for (var element in data['elements']) {
            final vetLat = element['lat'];
            final vetLon = element['lon'];
            vets.add(LatLng(vetLat, vetLon));
          }
        }

        setState(() {
          vetLocations = vets;
        });
      } else {
        print("Failed to fetch vets: ${response.statusCode}");
      }
    } catch (e) {
      print("Error fetching vets: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.pet.isEmpty) {
      return Center(
        child: Text(
          "Please select a pet from the drawer to view GPS tracking.",
          style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
          textAlign: TextAlign.center,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text("${widget.pet['name']}'s Location")),
      body: Column(
        children: [
          SizedBox(
            height: 300,
            child: currentLocation == null
                ? Center(child: CircularProgressIndicator())
                : FlutterMap(
                    options: MapOptions(
                      initialCenter: currentLocation!,
                      initialZoom: 15,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                        userAgentPackageName: 'com.example.app',
                      ),
                      MarkerLayer(
                        markers: [
                          // Pet marker
                          Marker(
                            point: currentLocation!,
                            width: 50,
                            height: 50,
                            child: Icon(
                              Icons.pets,
                              color: Colors.pink,
                              size: 40,
                            ),
                          ),
                          // Vet markers
                          for (var vet in vetLocations)
                            Marker(
                              point: vet,
                              width: 40,
                              height: 40,
                              child: Icon(
                                Icons.local_hospital,
                                color: Colors.green,
                                size: 35,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _searchNearestVets,
            child: const Text("Search Nearest Vet"),
          ),
        ],
      ),
    );
  }
}
