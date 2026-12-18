import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ProfileField {
  final String key;
  final String label;
  final IconData icon;

  const ProfileField(this.key, this.label, this.icon);
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const List<ProfileField> editableFields = [
    ProfileField('name', 'Full Name', Icons.person),
    ProfileField('studentId', 'Student ID', Icons.badge),
    ProfileField('phone', 'Phone', Icons.phone),
    ProfileField('level', 'Level', Icons.stairs),
    ProfileField('gpa', 'GPA', Icons.grade),
    ProfileField('hours', 'Completed Hours', Icons.menu_book),
    ProfileField('advisor', 'Academic Advisor', Icons.person_pin),
  ];

  Future<void> _changePassword(BuildContext context) async {
    final email = FirebaseAuth.instance.currentUser?.email;
    if (email == null) return;

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password reset email sent')),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not send reset email')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final uid = user?.uid;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Profile'),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load your profile'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data?.data() ?? {};
          final name = (data['name'] ?? '').toString();
          final isAdmin = data['role'] == 'admin';
          final role = isAdmin ? 'Admin' : 'Student';
          final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: CircleAvatar(
                  radius: 55,
                  backgroundColor: const Color(0xFFC9A04E),
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 44,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(child: Chip(label: Text(role))),
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.email,
                    color: Color(0xFFC9A04E),
                  ),
                  title: const Text('Email'),
                  subtitle: Text(
                    (data['email'] ?? user?.email ?? '').toString(),
                  ),
                ),
              ),
              ...editableFields.skip(1).map((f) {
                final value = (data[f.key] ?? '').toString();

                return Card(
                  child: ListTile(
                    leading: Icon(f.icon, color: const Color(0xFFC9A04E)),
                    title: Text(f.label),
                    subtitle: Text(value.isEmpty ? 'Not set' : value),
                  ),
                );
              }),
              const SizedBox(height: 20),
              if (isAdmin)
                ElevatedButton.icon(
                  onPressed: () async {
                    final saved = await showDialog<bool>(
                      context: context,
                      builder: (_) => _EditProfileDialog(
                        uid: uid!,
                        data: data,
                      ),
                    );

                    if (saved == true && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Profile updated')),
                      );
                    }
                  },
                  icon: const Icon(Icons.edit),
                  label: const Text('Edit Profile'),
                ),
              if (isAdmin) const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _changePassword(context),
                icon: const Icon(Icons.lock_reset),
                label: const Text('Change Password'),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  if (!context.mounted) return;

                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                icon: const Icon(Icons.logout),
                label: const Text('Logout'),
              ),
              const SizedBox(height: 20),
            ],
          );
        },
      ),
    );
  }
}

class _EditProfileDialog extends StatefulWidget {
  final String uid;
  final Map<String, dynamic> data;

  const _EditProfileDialog({
    required this.uid,
    required this.data,
  });

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  late final Map<String, TextEditingController> _controllers;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();

    _controllers = {
      for (final f in ProfileScreen.editableFields)
        f.key: TextEditingController(
          text: (widget.data[f.key] ?? '').toString(),
        ),
    };
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }

    super.dispose();
  }

  Future<void> _save() async {
    if (_controllers['name']!.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Name is required');
      return;
    }

    setState(() {
      _errorMessage = null;
      _isLoading = true;
    });

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.uid)
          .update({
        for (final f in ProfileScreen.editableFields)
          f.key: _controllers[f.key]!.text.trim(),
      });

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Profile update error: $e');

      if (mounted) {
        setState(
              () => _errorMessage = 'Could not save. Check your connection',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Profile'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final f in ProfileScreen.editableFields)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  controller: _controllers[f.key],
                  decoration: InputDecoration(
                    labelText: f.label,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
            if (_errorMessage != null)
              Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.red),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading
              ? null
              : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _save,
          child: _isLoading
              ? const SizedBox(
            height: 18,
            width: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
              : const Text('Save'),
        ),
      ],
    );
  }
}
