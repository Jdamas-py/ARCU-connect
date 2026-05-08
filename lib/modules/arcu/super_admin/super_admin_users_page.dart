import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SuperAdminUsersPage extends StatefulWidget {
  const SuperAdminUsersPage({super.key});

  @override
  State<SuperAdminUsersPage> createState() => _SuperAdminUsersPageState();
}

class _SuperAdminUsersPageState extends State<SuperAdminUsersPage> {
  String _filterRole = 'all';
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  final _roles = ['all', 'student', 'moderator', 'officer', 'admin', 'super_admin'];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Manage Users'),
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Search bar
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search by name or email...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
              onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
            ),
          ),
          // Role filter
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _roles.map((r) {
                  final selected = _filterRole == r;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(r == 'all' ? 'All' : r.replaceAll('_', ' ').toUpperCase()),
                      selected: selected,
                      onSelected: (_) => setState(() => _filterRole = r),
                      selectedColor: const Color(0xFF1A237E).withOpacity(0.2),
                      labelStyle: TextStyle(
                        color: selected ? const Color(0xFF1A237E) : Colors.black87,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                var docs = snapshot.data!.docs;

                // Filter by role
                if (_filterRole != 'all') {
                  docs = docs.where((d) => (d.data() as Map)['role'] == _filterRole).toList();
                }

                // Filter by search
                if (_searchQuery.isNotEmpty) {
                  docs = docs.where((d) {
                    final data = d.data() as Map;
                    final name = (data['fullName'] ?? '').toString().toLowerCase();
                    final email = (data['email'] ?? '').toString().toLowerCase();
                    return name.contains(_searchQuery) || email.contains(_searchQuery);
                  }).toList();
                }

                if (docs.isEmpty) {
                  return const Center(child: Text('No users found'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final doc = docs[i];
                    final data = doc.data() as Map<String, dynamic>;
                    final isSelf = doc.id == FirebaseAuth.instance.currentUser?.uid;
                    return _UserCard(
                      docId: doc.id,
                      data: data,
                      isSelf: isSelf,
                      onRoleChange: (newRole) => _changeRole(doc.id, newRole, data),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _changeRole(String userId, String newRole, Map<String, dynamic> userData) async {
    // Log the action
    await FirebaseFirestore.instance.collection('audit_logs').add({
      'action': 'role_change',
      'targetUserId': userId,
      'targetUserName': userData['fullName'],
      'oldRole': userData['role'],
      'newRole': newRole,
      'performedBy': FirebaseAuth.instance.currentUser?.uid,
      'timestamp': FieldValue.serverTimestamp(),
    });

    await FirebaseFirestore.instance.collection('users').doc(userId).update({
      'role': newRole,
      'roleAssignedAt': FieldValue.serverTimestamp(),
      'roleAssignedBy': FirebaseAuth.instance.currentUser?.uid,
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Role updated to ${newRole.replaceAll('_', ' ').toUpperCase()}'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }
}

class _UserCard extends StatelessWidget {
  final String docId;
  final Map<String, dynamic> data;
  final bool isSelf;
  final void Function(String) onRoleChange;

  const _UserCard({
    required this.docId,
    required this.data,
    required this.isSelf,
    required this.onRoleChange,
  });

  @override
  Widget build(BuildContext context) {
    final role = data['role'] ?? 'student';
    final roleColor = _roleColor(role);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: roleColor.withOpacity(0.15),
              child: Text(
                (data['fullName'] ?? 'U')[0].toUpperCase(),
                style: TextStyle(color: roleColor, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(data['fullName'] ?? 'Unknown',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      if (isSelf) ...[
                        const SizedBox(width: 6),
                        const Text('(You)',
                            style: TextStyle(color: Colors.grey, fontSize: 11)),
                      ],
                    ],
                  ),
                  Text(data['email'] ?? '',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                  if ((data['studentNumber'] ?? '').isNotEmpty)
                    Text(data['studentNumber'],
                        style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
                ],
              ),
            ),
            if (!isSelf)
              PopupMenuButton<String>(
                initialValue: role,
                onSelected: (newRole) {
                  if (newRole != role) {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Change Role'),
                        content: Text(
                          'Change ${data['fullName']} from ${role.replaceAll('_', ' ').toUpperCase()} to ${newRole.replaceAll('_', ' ').toUpperCase()}?',
                        ),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Cancel')),
                          ElevatedButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              onRoleChange(newRole);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1A237E),
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Confirm'),
                          ),
                        ],
                      ),
                    );
                  }
                },
                itemBuilder: (_) => [
                  'student',
                  'officer',
                  'moderator',
                  'admin',
                  'super_admin',
                ].map((r) => PopupMenuItem(
                      value: r,
                      child: Row(
                        children: [
                          Icon(_roleIcon(r), color: _roleColor(r), size: 16),
                          const SizedBox(width: 8),
                          Text(r.replaceAll('_', ' ').toUpperCase(),
                              style: const TextStyle(fontSize: 13)),
                          if (r == role) ...[
                            const Spacer(),
                            const Icon(Icons.check, size: 14, color: Colors.green),
                          ],
                        ],
                      ),
                    )).toList(),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: roleColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: roleColor.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        role.replaceAll('_', ' ').toUpperCase(),
                        style: TextStyle(
                            color: roleColor, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.arrow_drop_down, color: roleColor, size: 16),
                    ],
                  ),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: roleColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  role.replaceAll('_', ' ').toUpperCase(),
                  style: TextStyle(
                      color: roleColor, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Color _roleColor(String role) {
    switch (role) {
      case 'super_admin':
        return const Color(0xFF1A237E);
      case 'admin':
        return const Color(0xFF8B1538);
      case 'moderator':
        return const Color(0xFF2E7D32);
      case 'officer':
        return Colors.teal;
      default:
        return Colors.blueGrey;
    }
  }

  IconData _roleIcon(String role) {
    switch (role) {
      case 'super_admin':
        return Icons.shield;
      case 'admin':
        return Icons.admin_panel_settings;
      case 'moderator':
        return Icons.manage_accounts;
      case 'officer':
        return Icons.badge;
      default:
        return Icons.school;
    }
  }
}
