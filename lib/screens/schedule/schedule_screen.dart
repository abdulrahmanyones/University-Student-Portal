import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../data/sample_schedule.dart';

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  static const Color gold = Color(0xFFC49A00);

  static const List<String> days = [
    'Saturday',
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
  ];

  String _text(Map<String, dynamic> item, String key) =>
      (item[key] ?? '').toString();

  Widget _classCard(Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E5),
        borderRadius: BorderRadius.circular(10),
        border: const Border(
          left: BorderSide(color: gold, width: 4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.access_time, size: 17, color: gold),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _text(item, 'time'),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                _text(item, 'type'),
                style: const TextStyle(
                  color: gold,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _text(item, 'name'),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 5),
          Text(
            _text(item, 'code'),
            style: const TextStyle(color: Colors.grey),
          ),
          const Divider(),
          Row(
            children: [
              const Icon(Icons.person, size: 17, color: Colors.grey),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  _text(item, 'doctor'),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              const Icon(Icons.location_on, size: 17, color: Colors.grey),
              Text(
                _text(item, 'room'),
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F5FA),
      appBar: AppBar(
        title: const Text(
          'My Schedule',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: gold,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: uid == null
          ? const Center(child: Text('Please sign in again'))
          : _body(uid),
    );
  }

  Widget _body(String uid) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('enrollments')
          .snapshots(),
      builder: (context, enrollSnap) {
        if (enrollSnap.hasError) {
          return const Center(child: Text('Could not load the schedule'));
        }
        if (!enrollSnap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final enrolled = enrollSnap.data!.docs.map((d) => d.id).toSet();

        if (enrolled.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'You are not enrolled in any courses yet',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            ),
          );
        }

        final classes = sampleSchedule
            .where((c) => enrolled.contains(_text(c, 'code')))
            .toList();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: gold,
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Fall Semester 2026-2027',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'My enrolled courses',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ...days.map((day) {
              final dayClasses =
              classes.where((c) => c['day'] == day).toList()
                ..sort((a, b) => ((a['startHour'] ?? 0) as num)
                    .compareTo((b['startHour'] ?? 0) as num));

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.calendar_month, color: gold),
                          const SizedBox(width: 10),
                          Text(
                            day,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          if (dayClasses.isEmpty)
                            const Text(
                              'Free Day',
                              style: TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (dayClasses.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(12),
                          child: Center(
                            child: Text(
                              'No Classes Today',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                        ),
                      ...dayClasses.map(_classCard),
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}
