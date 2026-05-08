import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SuperAdminClubsPage extends StatefulWidget {
  const SuperAdminClubsPage({super.key});

  @override
  State<SuperAdminClubsPage> createState() => _SuperAdminClubsPageState();
}

class _SuperAdminClubsPageState extends State<SuperAdminClubsPage> {
  void _showCreateClubDialog() {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Club'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Club Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              await FirebaseFirestore.instance.collection('clubs').add({
                'name': nameCtrl.text.trim(),
                'description': descCtrl.text.trim(),
                'createdBy': FirebaseAuth.instance.currentUser?.uid,
                'createdAt': FieldValue.serverTimestamp(),
                'memberCount': 0,
                'officers': [],
                'moderators': [],
              });
              if (ctx.mounted) Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1A237E),
              foregroundColor: Colors.white,
            ),
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showAssignModeratorDialog(String clubId, String clubName) async {
    // Get users with moderator or officer role
    final usersSnap = await FirebaseFirestore.instance
        .collection('users')
        .where('role', whereIn: ['moderator', 'officer', 'admin'])
        .get();

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Assign Moderator to $clubName'),
        content: SizedBox(
          width: double.maxFinite,
          child: usersSnap.docs.isEmpty
              ? const Text('No moderators/officers found. Assign roles first.')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: usersSnap.docs.length,
                  itemBuilder: (_, i) {
                    final data = usersSnap.docs[i].data();
                    return ListTile(
                      title: Text(data['fullName'] ?? 'Unknown'),
                      subtitle: Text(data['role'] ?? ''),
                      onTap: () async {
                        final uid = usersSnap.docs[i].id;
                        // Update club
                        await FirebaseFirestore.instance
                            .collection('clubs')
                            .doc(clubId)
                            .update({
                          'moderators': FieldValue.arrayUnion([uid]),
                        });
                        // Update user
                        await FirebaseFirestore.instance
                            .collection('users')
                            .doc(uid)
                            .update({
                          'moderatorOf': FieldValue.arrayUnion([clubId]),
                        });
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${data['fullName']} assigned to $clubName'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Manage Clubs'),
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateClubDialog,
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New Club'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('clubs').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return const Center(child: Text('No clubs yet. Create one!'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final doc = docs[i];
              final data = doc.data() as Map<String, dynamic>;
              final moderators = (data['moderators'] as List?)?.length ?? 0;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A237E).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.groups, color: Color(0xFF1A237E)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(data['name'] ?? 'Unnamed',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold, fontSize: 15)),
                                Text('$moderators moderator${moderators != 1 ? 's' : ''}',
                                    style: TextStyle(
                                        color: Colors.grey.shade600, fontSize: 12)),
                              ],
                            ),
                          ),
                          PopupMenuButton(
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                onTap: () => _showAssignModeratorDialog(doc.id, data['name'] ?? ''),
                                child: const Row(
                                  children: [
                                    Icon(Icons.person_add, size: 16),
                                    SizedBox(width: 8),
                                    Text('Assign Moderator'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                onTap: () => _confirmDelete(doc.id, data['name'] ?? ''),
                                child: const Row(
                                  children: [
                                    Icon(Icons.delete, size: 16, color: Colors.red),
                                    SizedBox(width: 8),
                                    Text('Delete Club',
                                        style: TextStyle(color: Colors.red)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      if ((data['description'] ?? '').isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(data['description'],
                            style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _confirmDelete(String clubId, String clubName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Club'),
        content: Text('Delete "$clubName"? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await FirebaseFirestore.instance.collection('clubs').doc(clubId).delete();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
