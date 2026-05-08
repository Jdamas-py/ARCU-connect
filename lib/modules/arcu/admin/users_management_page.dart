import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UsersManagementPage extends StatefulWidget {
  const UsersManagementPage({super.key});

  @override
  State<UsersManagementPage> createState() => _UsersManagementPageState();
}

class _UsersManagementPageState extends State<UsersManagementPage> {
  String _filterRole = 'all';
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  // Admin can assign moderator/officer but NOT admin/super_admin
  final _assignableRoles = ['student', 'officer', 'moderator'];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Search
        Padding(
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
        // Role filter chips
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['all', 'student', 'moderator', 'officer', 'admin'].map((r) {
                final selected = _filterRole == r;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(r == 'all' ? 'All' : r.toUpperCase()),
                    selected: selected,
                    onSelected: (_) => setState(() => _filterRole = r),
                    selectedColor: const Color(0xFF8B1538).withOpacity(0.2),
                    labelStyle: TextStyle(
                      color: selected ? const Color(0xFF8B1538) : Colors.black87,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('users').snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

              var docs = snapshot.data!.docs;

              if (_filterRole != 'all') {
                docs = docs.where((d) => (d.data() as Map)['role'] == _filterRole).toList();
              }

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
                padding: const EdgeInsets.all(12),
                itemCount: docs.length,
                itemBuilder: (context, i) {
                  final doc = docs[i];
                  final data = doc.data() as Map<String, dynamic>;
                  final role = data['role'] ?? 'student';
                  final isSelf = doc.id == FirebaseAuth.instance.currentUser?.uid;
                  final canChange = !isSelf && role != 'admin' && role != 'super_admin';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: const Color(0xFF8B1538).withOpacity(0.1),
                            child: Text(
                              (data['fullName'] ?? 'U')[0].toUpperCase(),
                              style: const TextStyle(
                                  color: Color(0xFF8B1538), fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(data['fullName'] ?? 'Unknown',
                                    style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text(data['email'] ?? '',
                                    style: TextStyle(
                                        color: Colors.grey.shade600, fontSize: 12)),
                                if ((data['studentNumber'] ?? '').isNotEmpty)
                                  Text(data['studentNumber'],
                                      style: TextStyle(
                                          color: Colors.grey.shade500, fontSize: 11)),
                              ],
                            ),
                          ),
                          if (canChange)
                            PopupMenuButton<String>(
                              initialValue: role,
                              onSelected: (newRole) {
                                if (newRole != role) {
                                  _changeRole(doc.id, newRole, data);
                                }
                              },
                              itemBuilder: (_) => _assignableRoles
                                  .map((r) => PopupMenuItem(
                                        value: r,
                                        child: Row(
                                          children: [
                                            Text(r.toUpperCase(),
                                                style: const TextStyle(fontSize: 13)),
                                            if (r == role) ...[
                                              const Spacer(),
                                              const Icon(Icons.check,
                                                  size: 14, color: Colors.green),
                                            ],
                                          ],
                                        ),
                                      ))
                                  .toList(),
                              child: _RoleBadge(role: role),
                            )
                          else
                            _RoleBadge(role: role),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _changeRole(String userId, String newRole, Map<String, dynamic> data) async {
    await FirebaseFirestore.instance.collection('users').doc(userId).update({
      'role': newRole,
      'roleAssignedAt': FieldValue.serverTimestamp(),
      'roleAssignedBy': FirebaseAuth.instance.currentUser?.uid,
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${data['fullName']} is now ${newRole.toUpperCase()}'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }
}

class _RoleBadge extends StatelessWidget {
  final String role;
  const _RoleBadge({required this.role});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (role) {
      case 'super_admin':
        color = const Color(0xFF1A237E);
        break;
      case 'admin':
        color = const Color(0xFF8B1538);
        break;
      case 'moderator':
        color = const Color(0xFF2E7D32);
        break;
      case 'officer':
        color = Colors.teal;
        break;
      default:
        color = Colors.blueGrey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        role.replaceAll('_', ' ').toUpperCase(),
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}
