import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PetPage extends StatelessWidget {
  final String uid;
  final String petId;

  const PetPage({super.key, required this.uid, required this.petId});

  @override
  Widget build(BuildContext context) {
    final petRef = FirebaseFirestore.instance
        .collection("users")
        .doc(uid)
        .collection("pets")
        .doc(petId);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Pet Details"),
        backgroundColor: Colors.pink,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: petRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text("Error loading pet"));
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: CircularProgressIndicator());
          }

          final pet = snapshot.data!;
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "${pet['name']} (${pet['species']})",
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text("Breed: ${pet['breed']}"),
                Text("Age: ${pet['age']}"),
                Text("Gender: ${pet['gender']}"),
              ],
            ),
          );
        },
      ),
    );
  }
}
