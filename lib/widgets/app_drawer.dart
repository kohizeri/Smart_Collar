import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class AppDrawer extends StatefulWidget {
  final Function(Map<String, dynamic>, String) onPetSelected;
  const AppDrawer({super.key, required this.onPetSelected});

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  DatabaseReference? _userRef;

  @override
  void initState() {
    super.initState();
    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      final database = FirebaseDatabase.instanceFor(
        app: _auth.app,
        databaseURL:
            "https://smartcollar-c69c1-default-rtdb.asia-southeast1.firebasedatabase.app/",
      );
      // 👇 point directly to the user's node
      _userRef = database.ref("users/$uid");
    }
  }

  void _addPetDialog() {
    final nameController = TextEditingController();
    final ageController = TextEditingController();
    final speciesController = TextEditingController();
    final breedController = TextEditingController();
    final collarPetIdController = TextEditingController();
    String selectedGender = "Male";

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Add New Pet"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: collarPetIdController,
                decoration: const InputDecoration(
                  labelText: "Collar ID",
                  hintText: "Enter the collarId from your device",
                ),
              ),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: "Pet Name"),
              ),
              TextField(
                controller: ageController,
                decoration: const InputDecoration(labelText: "Age (years)"),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: speciesController,
                decoration: const InputDecoration(labelText: "Species"),
              ),
              TextField(
                controller: breedController,
                decoration: const InputDecoration(labelText: "Breed"),
              ),
              DropdownButtonFormField<String>(
                value: selectedGender,
                decoration: const InputDecoration(labelText: "Gender"),
                items: ["Male", "Female"]
                    .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) selectedGender = v;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              final collarId = collarPetIdController.text.trim();
              final name = nameController.text.trim();

              if (collarId.isEmpty || name.isEmpty) return;

              if (_userRef == null) {
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Not signed in / DB not initialized"),
                  ),
                );
                return;
              }

              // Save pet directly under user/{uid}/{collarId}
              await _userRef!.child(collarId).set({
                "collarId": collarId,
                "name": name,
                "age": int.tryParse(ageController.text.trim()) ?? 0,
                "species": speciesController.text.trim(),
                "breed": breedController.text.trim(),
                "gender": selectedGender,
                "createdAt": ServerValue.timestamp,
              });

              Navigator.of(ctx).pop();

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Pet added with collarId: $collarId")),
              );
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  Future<void> _logout() async {
    await _auth.signOut();
    if (mounted) {
      Navigator.of(context).pushReplacementNamed("/login");
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_userRef == null) {
      return Drawer(
        child: Column(
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.pink),
              child: Text(
                'My Pets',
                style: TextStyle(color: Colors.white, fontSize: 24),
              ),
            ),
            const Expanded(child: Center(child: Text('Not signed in'))),
            ListTile(
              leading: const Icon(Icons.add, color: Colors.green),
              title: const Text("Add Pet"),
              onTap: _addPetDialog,
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text("Logout"),
              onTap: _logout,
            ),
          ],
        ),
      );
    }

    return Drawer(
      child: Column(
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: Colors.pink),
            child: Text(
              'My Pets',
              style: TextStyle(color: Colors.white, fontSize: 24),
            ),
          ),

          // 🐾 Pet list
          Expanded(
            child: StreamBuilder<DatabaseEvent>(
              stream: _userRef!.onValue,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text("Error loading pets"));
                }
                if (!snapshot.hasData ||
                    snapshot.data!.snapshot.value == null) {
                  return const Center(child: Text("No pets added yet"));
                }

                final raw = snapshot.data!.snapshot.value!;
                final map = Map<String, dynamic>.from(raw as Map);
                final entries = map.entries.toList();

                return ListView.builder(
                  itemCount: entries.length,
                  itemBuilder: (context, i) {
                    final collarId = entries[i].key;
                    final petData = Map<String, dynamic>.from(entries[i].value);

                    final name = petData['name'] ?? 'Unnamed';
                    final species = petData['species'] ?? '';
                    final age = petData['age']?.toString() ?? '-';
                    final gender = petData['gender'] ?? '';

                    return ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.pets)),
                      title: Text(
                        "$name ${species.isNotEmpty ? '($species)' : ''}",
                      ),
                      subtitle: Text("Age: $age  •  Gender: $gender"),
                      onTap: () {
                        Navigator.pop(context);
                        widget.onPetSelected(petData, collarId);
                      },
                      trailing: IconButton(
                        icon: const Icon(Icons.copy, size: 18),
                        tooltip: "Copy collarId",
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: collarId));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text("Copied collarId: $collarId"),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),

          const Divider(),

          // ➕ Add Pet + 🚪 Logout
          SafeArea(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.add, color: Colors.green),
                  title: const Text("Add Pet"),
                  onTap: _addPetDialog,
                ),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text("Logout"),
                  onTap: _logout,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
