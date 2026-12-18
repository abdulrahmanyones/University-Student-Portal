import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'StudentGradesScreen.dart';

class GradesScreen extends StatelessWidget {
  const GradesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Scaffold(
        body: Center(child: Text('Please sign in again')),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream:
      FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (context, userSnap) {
        if (!userSnap.hasData && !userSnap.hasError) {
          return Scaffold(
            appBar: AppBar(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              title: const Text('Grades'),
            ),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        final role = (userSnap.data?.data()?['role'] ?? '').toString().trim();
        final isAdmin = role == 'admin';

        return StudentGradesScreen(
          uid: uid,
          title: 'Grades',
          canEdit: isAdmin,
        );
      },
    );
  }
}
