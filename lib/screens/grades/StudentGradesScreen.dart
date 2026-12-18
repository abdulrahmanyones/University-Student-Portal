import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'GradeFormScreen.dart';

class StudentGradesScreen extends StatelessWidget {
  final String uid;
  final String title;
  final bool canEdit;

  const StudentGradesScreen({
    super.key,
    required this.uid,
    required this.title,
    required this.canEdit,
  });

  CollectionReference<Map<String, dynamic>> get _ref => FirebaseFirestore
      .instance
      .collection('users')
      .doc(uid)
      .collection('grades');

  String _n(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  Future<void> _openForm(BuildContext context, {Map<String, dynamic>? data}) async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => GradeFormScreen(uid: uid, data: data),
      ),
    );
    if (result != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result)),
      );
    }
  }

  Future<void> _delete(BuildContext context, String code) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete grade'),
        content: Text('Delete the grade of $code?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await _ref.doc(code).delete();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Grade deleted')),
      );
    } catch (e) {
      debugPrint('Delete grade error: $e');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Delete failed. Please try again')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text(title),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Color(0xFFC9A04E),
            tabs: [
              Tab(text: 'Midterm'),
              Tab(text: 'Final'),
            ],
          ),
        ),
        floatingActionButton: canEdit
            ? FloatingActionButton(
          backgroundColor: const Color(0xFFC9A04E),
          foregroundColor: Colors.white,
          onPressed: () => _openForm(context),
          child: const Icon(Icons.add),
        )
            : null,
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _ref.snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(child: Text('Could not load grades'));
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final docs = (snapshot.data?.docs ?? []).toList()
              ..sort((a, b) => (a.data()['code'] ?? '')
                  .toString()
                  .compareTo((b.data()['code'] ?? '').toString()));

            if (docs.isEmpty) {
              return Center(
                child: Text(
                  canEdit ? 'No grades yet. Tap + to add' : 'No grades yet',
                  style: const TextStyle(color: Colors.grey, fontSize: 16),
                ),
              );
            }

            return TabBarView(
              children: [
                _list(context, docs, true),
                _list(context, docs, false),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _list(
      BuildContext context,
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      bool midterm,
      ) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: docs.length,
      itemBuilder: (context, index) => _card(context, docs[index], midterm),
    );
  }

  Widget _card(
      BuildContext context,
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
      bool midterm,
      ) {
    final g = doc.data();
    final name = (g['name'] ?? '').toString();
    final code = (g['code'] ?? doc.id).toString();
    final score = (g[midterm ? 'midterm' : 'finalGrade'] as num?)?.toDouble();
    final max = (g[midterm ? 'midtermMax' : 'finalMax'] as num?)?.toDouble() ?? 0;
    final hasScore = score != null && max > 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (canEdit)
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    onSelected: (value) {
                      if (value == 'edit') {
                        _openForm(context, data: g);
                      } else if (value == 'delete') {
                        _delete(context, doc.id);
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(code, style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  hasScore ? '${_n(score)} / ${_n(max)}' : 'Not available yet',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: hasScore ? Colors.black : Colors.orange,
                  ),
                ),
                Icon(
                  hasScore ? Icons.check_circle : Icons.hourglass_empty,
                  color: hasScore ? Colors.green : Colors.orange,
                ),
              ],
            ),
            if (hasScore) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: (score / max).clamp(0.0, 1.0),
                color: const Color(0xFFC9A04E),
              ),
            ],
          ],
        ),
      ),
    );
  }
}