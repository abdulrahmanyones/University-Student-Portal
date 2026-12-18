import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../data/sample_courses.dart';
import '../../models/course.dart';
import '../grades/manage_enrollments_screen.dart';
import 'course_details_screen.dart';

class CoursesScreen extends StatelessWidget {
  const CoursesScreen({super.key});

  Future<void> _chooseCourses(BuildContext context, String uid) async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => ManageEnrollmentsScreen(uid: uid),
      ),
    );
    if (result != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result)),
      );
    }
  }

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
        final userData = userSnap.data?.data();
        final isAdmin = (userData?['role'] ?? '').toString().trim() == 'admin';
        final userLoading = !userSnap.hasData && !userSnap.hasError;

        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: const Text('Courses'),
          ),
          floatingActionButton: isAdmin
              ? FloatingActionButton(
            backgroundColor: const Color(0xFFC9A04E),
            foregroundColor: Colors.white,
            tooltip: 'Choose my courses',
            onPressed: () => _chooseCourses(context, uid),
            child: const Icon(Icons.add),
          )
              : null,
          body: userLoading
              ? const Center(child: CircularProgressIndicator())
              : _body(context, isAdmin, uid),
        );
      },
    );
  }

  Widget _body(BuildContext context, bool isAdmin, String uid) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('enrollments')
          .snapshots(),
      builder: (context, enrollSnap) {
        if (enrollSnap.hasError) {
          return const Center(child: Text('Could not load courses'));
        }
        if (!enrollSnap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final enrolled = enrollSnap.data!.docs.map((d) => d.id).toSet();
        final courses = sampleCourses
            .where((c) => enrolled.contains(c.code))
            .toList()
          ..sort((a, b) => a.code.compareTo(b.code));

        return _list(context, courses, isAdmin);
      },
    );
  }

  Widget _list(BuildContext context, List<Course> courses, bool isAdmin) {
    if (courses.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            isAdmin
                ? 'No courses yet. Tap + to choose your courses'
                : 'You are not enrolled in any courses yet',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey, fontSize: 16),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      itemCount: courses.length,
      itemBuilder: (context, index) {
        final course = courses[index];

        return Card(
          elevation: 3,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: const CircleAvatar(
              backgroundColor: Color(0xFFC9A04E),
              child: Icon(Icons.menu_book, color: Colors.white),
            ),
            title: Text(
              course.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('${course.code} • ${course.instructor}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CourseDetailsScreen(course: course),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
