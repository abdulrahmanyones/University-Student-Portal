import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../data/sample_courses.dart';

class GradeFormScreen extends StatefulWidget {
  final String uid;
  final Map<String, dynamic>? data;

  const GradeFormScreen({super.key, required this.uid, this.data});

  @override
  State<GradeFormScreen> createState() => _GradeFormScreenState();
}

class _GradeFormScreenState extends State<GradeFormScreen> {
  final TextEditingController _midtermController = TextEditingController();
  final TextEditingController _midtermMaxController = TextEditingController();
  final TextEditingController _finalController = TextEditingController();
  final TextEditingController _finalMaxController = TextEditingController();

  Map<String, String> _courses = {};
  bool _loadingCourses = true;
  String? _courseCode;

  bool _isLoading = false;
  String? _errorMessage;

  bool get _isEditing => widget.data != null;

  String _numText(dynamic v) {
    if (v is! num) return '';
    final d = v.toDouble();
    return d == d.roundToDouble() ? d.toInt().toString() : d.toString();
  }

  double? _parse(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

  @override
  void initState() {
    super.initState();
    final d = widget.data;
    if (d != null) {
      _midtermController.text = _numText(d['midterm']);
      _midtermMaxController.text = _numText(d['midtermMax']);
      _finalController.text = _numText(d['finalGrade']);
      _finalMaxController.text = _numText(d['finalMax']);
    }
    _loadCourses();
  }

  @override
  void dispose() {
    _midtermController.dispose();
    _midtermMaxController.dispose();
    _finalController.dispose();
    _finalMaxController.dispose();
    super.dispose();
  }

  Future<void> _loadCourses() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.uid)
          .collection('enrollments')
          .get();
      final enrolled = snap.docs.map((d) => d.id).toSet();
      final editingCode = widget.data?['code']?.toString();

      final map = {
        for (final c in sampleCourses)
          if (enrolled.contains(c.code) || c.code == editingCode)
            c.code: c.name,
      };

      if (!mounted) return;
      setState(() {
        _courses = map;
        _courseCode = map.containsKey(editingCode) ? editingCode : null;
        _loadingCourses = false;
        if (map.isEmpty) {
          _errorMessage =
          'No courses yet. Choose your courses from the Courses page first';
        }
      });
    } catch (e) {
      debugPrint('Load courses error: $e');
      if (mounted) {
        setState(() {
          _loadingCourses = false;
          _errorMessage = 'Could not load courses';
        });
      }
    }
  }

  Future<void> _save() async {
    final midtermMax = _parse(_midtermMaxController.text);
    final finalMax = _parse(_finalMaxController.text);
    final midtermText = _midtermController.text.trim();
    final finalText = _finalController.text.trim();
    final midterm = midtermText.isEmpty ? null : _parse(midtermText);
    final finalGrade = finalText.isEmpty ? null : _parse(finalText);

    if (_courseCode == null ||
        midtermMax == null ||
        midtermMax <= 0 ||
        finalMax == null ||
        finalMax <= 0) {
      setState(() =>
      _errorMessage = 'Select a course and enter valid maximum marks');
      return;
    }
    if ((midtermText.isNotEmpty &&
        (midterm == null || midterm < 0 || midterm > midtermMax)) ||
        (finalText.isNotEmpty &&
            (finalGrade == null || finalGrade < 0 || finalGrade > finalMax))) {
      setState(() =>
      _errorMessage = 'Grades must be numbers between 0 and the maximum');
      return;
    }

    setState(() {
      _errorMessage = null;
      _isLoading = true;
    });

    try {
      final ref = FirebaseFirestore.instance
          .collection('users')
          .doc(widget.uid)
          .collection('grades')
          .doc(_courseCode);

      if (!_isEditing && (await ref.get()).exists) {
        setState(() => _errorMessage =
        'A grade for this course already exists. Edit it instead');
        return;
      }

      await ref.set({
        'name': _courses[_courseCode],
        'code': _courseCode,
        'midtermMax': midtermMax,
        'finalMax': finalMax,
        if (midterm != null) 'midterm': midterm,
        if (finalGrade != null) 'finalGrade': finalGrade,
      });

      if (!mounted) return;
      Navigator.pop(context, _isEditing ? 'Grade updated' : 'Grade added');
    } catch (e) {
      debugPrint('Grade save error: $e');
      if (mounted) {
        setState(() => _errorMessage = 'Could not save. Check your connection');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _numberField(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final codes = _courses.keys.toList()..sort();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(_isEditing ? 'Edit Grade' : 'New Grade'),
      ),
      body: _loadingCourses
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              value: _courseCode,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Course',
                border: OutlineInputBorder(),
              ),
              items: codes
                  .map((code) => DropdownMenuItem(
                value: code,
                child: Text(
                  '$code - ${_courses[code]}',
                  overflow: TextOverflow.ellipsis,
                ),
              ))
                  .toList(),
              onChanged: _isEditing
                  ? null
                  : (value) => setState(() => _courseCode = value),
            ),
            const SizedBox(height: 16),
            _numberField(_midtermController, 'Midterm grade (optional)'),
            const SizedBox(height: 16),
            _numberField(_midtermMaxController, 'Midterm maximum'),
            const SizedBox(height: 16),
            _numberField(_finalController, 'Final grade (optional)'),
            const SizedBox(height: 16),
            _numberField(_finalMaxController, 'Final maximum'),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            ],
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isLoading ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
                  : Text(
                _isEditing ? 'Save Changes' : 'Add Grade',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
