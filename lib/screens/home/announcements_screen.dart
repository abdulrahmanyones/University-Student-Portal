import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  final CollectionReference<Map<String, dynamic>> _ref =
  FirebaseFirestore.instance.collection('announcements');

  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (!mounted) return;
      setState(() {
        _isAdmin = doc.data()?['role'] == 'admin';
      });
    } catch (e) {
      if (!mounted) return;
      _showMessage('Could not load user role');
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _showForm({String? id, String? oldTitle, String? oldBody}) async {
    final titleController = TextEditingController(text: oldTitle ?? '');
    final bodyController = TextEditingController(text: oldBody ?? '');
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(id == null ? 'New Announcement' : 'Edit Announcement'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Title'),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Title is required'
                      : null,
                ),
                TextFormField(
                  controller: bodyController,
                  decoration: const InputDecoration(labelText: 'Details'),
                  maxLines: 3,
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Details are required'
                      : null,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final title = titleController.text.trim();
                final body = bodyController.text.trim();
                Navigator.pop(dialogContext);
                try {
                  if (id == null) {
                    await _ref.add({
                      'title': title,
                      'body': body,
                      'createdAt': FieldValue.serverTimestamp(),
                      'createdBy': FirebaseAuth.instance.currentUser?.uid,
                    });
                    _showMessage('Announcement added');
                  } else {
                    await _ref.doc(id).update({
                      'title': title,
                      'body': body,
                      'updatedAt': FieldValue.serverTimestamp(),
                    });
                    _showMessage('Announcement updated');
                  }
                } catch (e) {
                  _showMessage('Operation failed: $e');
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    titleController.dispose();
    bodyController.dispose();
  }

  Future<void> _confirmDelete(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete announcement'),
        content: const Text('Are you sure you want to delete this announcement?'),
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
      await _ref.doc(id).delete();
      _showMessage('Announcement deleted');
    } catch (e) {
      _showMessage('Delete failed: $e');
    }
  }

  String _formatDate(Timestamp? ts) {
    if (ts == null) return '';
    final d = ts.toDate();
    return '${d.day}/${d.month}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Announcements')),
      floatingActionButton: _isAdmin
          ? FloatingActionButton(
        onPressed: () => _showForm(),
        child: const Icon(Icons.add),
      )
          : null,
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _ref.orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Failed to load announcements. Check your connection.'),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(child: Text('No announcements yet'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();
              final title = (data['title'] ?? '') as String;
              final body = (data['body'] ?? '') as String;
              final createdAt = data['createdAt'] as Timestamp?;
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.campaign, color: Color(0xFFC9A04E)),
                  title: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text('$body\n${_formatDate(createdAt)}'),
                  isThreeLine: true,
                  trailing: _isAdmin
                      ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () => _showForm(
                          id: doc.id,
                          oldTitle: title,
                          oldBody: body,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _confirmDelete(doc.id),
                      ),
                    ],
                  )
                      : null,
                ),
              );
            },
          );
        },
      ),
    );
  }
}