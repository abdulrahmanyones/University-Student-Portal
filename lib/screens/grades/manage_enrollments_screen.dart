import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../data/sample_courses.dart';

class ManageEnrollmentsScreen extends StatefulWidget {
  final String uid;

  const ManageEnrollmentsScreen({super.key, required this.uid});

  @override
  State<ManageEnrollmentsScreen> createState() =>
      _ManageEnrollmentsScreenState();
}

class _ManageEnrollmentsScreenState extends State<ManageEnrollmentsScreen> {
  static const String semester = 'Fall 2026-27';

  Set<String> _original = {};
  Set<String> _selected = {};
  bool _loading = true;
  bool _saving = false;
  String? _error;

  CollectionReference<Map<String, dynamic>> get _enrollRef =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(widget.uid)
          .collection('enrollments');

  CollectionReference<Map<String, dynamic>> get _gradesRef =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(widget.uid)
          .collection('grades');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final enrollSnap = await _enrollRef.get();
      final enrolled = enrollSnap.docs.map((d) => d.id).toSet();

      if (!mounted) return;
      setState(() {
        _original = enrolled;
        _selected = {...enrolled};
        _loading = false;
      });
    } catch (e) {
      debugPrint('Load enrollments error: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load courses';
      });
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final batch = FirebaseFirestore.instance.batch();

      for (final code in _selected.difference(_original)) {
        batch.set(_enrollRef.doc(code), {
          'semester': semester,
          'enrolledAt': FieldValue.serverTimestamp(),
        });
      }
      for (final code in _original.difference(_selected)) {
        batch.delete(_enrollRef.doc(code));
        // لما تشيل المادة، درجتها بتتمسح معاها
        batch.delete(_gradesRef.doc(code));
      }

      await batch.commit();

      if (!mounted) return;
      Navigator.pop(context, 'Courses updated');
    } catch (e) {
      debugPrint('Save enrollments error: $e');
      if (mounted) {
        setState(() => _error = 'Could not save. Check your connection');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final courses = [...sampleCourses]
      ..sort((a, b) => a.code.compareTo(b.code));

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Choose My Courses'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: courses.length,
              itemBuilder: (context, i) {
                final course = courses[i];
                return CheckboxListTile(
                  activeColor: const Color(0xFFC9A04E),
                  value: _selected.contains(course.code),
                  title: Text(course.name),
                  subtitle: Text('${course.code} • ${course.instructor}'),
                  onChanged: (v) => setState(() {
                    if (v == true) {
                      _selected.add(course.code);
                    } else {
                      _selected.remove(course.code);
                    }
                  }),
                );
              },
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                _error!,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _saving
                    ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Text(
                  'Save',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
