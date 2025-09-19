import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'home_dashboard.dart';
import 'gps_tracking.dart';
import 'package:firebase_core/firebase_core.dart';
import 'health_records.dart';
import 'notifications.dart';
import '../widgets/app_drawer.dart';

class MainScreen extends StatefulWidget {
  final Map<String, dynamic>? selectedPet; // Nullable
  final String? petId; // Nullable

  const MainScreen({super.key, this.selectedPet, this.petId});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  Map<String, dynamic> currentPet = {};
  String? currentPetId;
  List<Widget> _pages = [];

  @override
  void initState() {
    super.initState();
    _initializeCurrentPet();
  }

  Future<void> _initializeCurrentPet() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    Map<String, dynamic> firstPetData = {};
    String firstPetId = '';

    final database = FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL:
          "https://smartcollar-c69c1-default-rtdb.asia-southeast1.firebasedatabase.app/",
    );

    final petsRef = database.ref("users/$uid/pets");

    final snapshot = await petsRef.get();
    if (snapshot.exists) {
      final petsMap = Map<String, dynamic>.from(snapshot.value as Map);
      if (petsMap.isNotEmpty) {
        firstPetId = petsMap.keys.first;
        firstPetData = Map<String, dynamic>.from(petsMap[firstPetId]);
      }
    }

    if (!mounted) return;
    setState(() {
      currentPet = firstPetData;
      currentPetId = firstPetId;
      _buildPages();
    });
  }

  void _buildPages() {
    _pages = [
      HomeDashboard(pet: currentPet, petId: currentPetId),
      GpsTrackingPage(pet: currentPet, petId: currentPetId),
      HealthRecordsPage(pet: currentPet, petId: currentPetId),
      NotificationsScreen(pet: currentPet, petId: currentPetId),
    ];
  }

  void _onPetChanged(Map<String, dynamic> newPet, String newPetId) {
    if (!mounted) return;
    setState(() {
      currentPet = newPet;
      currentPetId = newPetId;
      _selectedIndex = 0;
      _buildPages();
    });
  }

  void _onItemTapped(int index) {
    if (!mounted) return;
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(currentPet['name'] ?? "Select a Pet"),
        backgroundColor: Colors.pink,
      ),
      drawer: AppDrawer(onPetSelected: _onPetChanged),
      body: _pages.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: Colors.pink,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(icon: Icon(Icons.map), label: "GPS"),
          BottomNavigationBarItem(icon: Icon(Icons.pets), label: "Health"),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications),
            label: "Alerts",
          ),
        ],
      ),
    );
  }
}
