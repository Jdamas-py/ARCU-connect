import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SuperAdminAuditPage extends StatelessWidget {
  const SuperAdminAuditPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Audit Log'),
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('audit_logs')
            .orderBy('timestamp', descending: true)
            .limit(100)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.history, size: 64, color: Colors.grey.shade300),
                  const SizedBox(height: 12),
                  Text('No audit logs yet', style: TextStyle(color: Colors.grey.shade500)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final data = docs[i].data() as Map<String, dynamic>;
              final action = data['action'] ?? 'unknown';
              final ts = data['timestamp'] as Timestamp?;
              final timeStr = ts != null
                  ? '${ts.toDate().day}/${ts.toDate().month}/${ts.toDate().year} ${ts.toDate().hour}:${ts.toDate().minute.toString().padLeft(2, '0')}'
                  : 'Unknown time';

              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                child: ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _actionColor(action).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(_actionIcon(action), color: _actionColor(action), size: 18),
                  ),
                  title: Text(_actionLabel(action, data),
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  subtitle: Text(timeStr,
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _actionLabel(String action, Map data) {
    switch (action) {
      case 'role_change':
        return '${data['targetUserName']} → ${(data['newRole'] ?? '').toString().replaceAll('_', ' ').toUpperCase()}';
      default:
        return action.replaceAll('_', ' ').toUpperCase();
    }
  }

  Color _actionColor(String action) {
    switch (action) {
      case 'role_change':
        return const Color(0xFF1A237E);
      case 'club_delete':
        return Colors.red;
      case 'club_create':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  IconData _actionIcon(String action) {
    switch (action) {
      case 'role_change':
        return Icons.manage_accounts;
      case 'club_delete':
        return Icons.delete;
      case 'club_create':
        return Icons.add_circle;
      default:
        return Icons.history;
    }
  }
}
