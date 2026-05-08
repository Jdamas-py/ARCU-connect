import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/notification_service.dart';
import '../services/push_notification_service.dart';

class ModeratorApplicationsPage extends StatefulWidget {
  final String clubId;
  const ModeratorApplicationsPage({super.key, required this.clubId});

  @override
  State<ModeratorApplicationsPage> createState() => _ModeratorApplicationsPageState();
}

class _ModeratorApplicationsPageState extends State<ModeratorApplicationsPage> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    if (widget.clubId.isEmpty) {
      return const Center(child: Text('No club assigned.'));
    }

    return Column(
      children: [
        // Filter chips
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['all', 'pending', 'accepted', 'rejected'].map((f) {
                final selected = _filter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f.toUpperCase()),
                    selected: selected,
                    onSelected: (_) => setState(() => _filter = f),
                    selectedColor: const Color(0xFF2E7D32).withOpacity(0.2),
                    labelStyle: TextStyle(
                      color: selected ? const Color(0xFF2E7D32) : Colors.black87,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _filter == 'all'
                ? FirebaseFirestore.instance
                    .collection('applications')
                    .where('clubId', isEqualTo: widget.clubId)
                    .orderBy('submittedAt', descending: true)
                    .snapshots()
                : FirebaseFirestore.instance
                    .collection('applications')
                    .where('clubId', isEqualTo: widget.clubId)
                    .where('status', isEqualTo: _filter)
                    .orderBy('submittedAt', descending: true)
                    .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.assignment_outlined, size: 64, color: Colors.grey.shade300),
                      const SizedBox(height: 12),
                      Text('No ${_filter == 'all' ? '' : _filter} applications',
                          style: TextStyle(color: Colors.grey.shade500)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: snapshot.data!.docs.length,
                itemBuilder: (context, i) {
                  final doc = snapshot.data!.docs[i];
                  final data = doc.data() as Map<String, dynamic>;
                  return _ApplicationCard(
                    docId: doc.id,
                    data: data,
                    onDecision: (status) => _updateStatus(doc.id, status),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _updateStatus(String docId, String status) async {
    // Get application data first so we can notify the student
    final appDoc = await FirebaseFirestore.instance
        .collection('applications')
        .doc(docId)
        .get();
    final appData = appDoc.data() ?? {};

    await FirebaseFirestore.instance
        .collection('applications')
        .doc(docId)
        .update({'status': status, 'reviewedAt': FieldValue.serverTimestamp()});

    // Send in-app notification to the student
    final studentId = appData['studentId'] as String?;
    final clubName = appData['clubName'] as String? ?? 'the club';
    if (studentId != null && studentId.isNotEmpty) {
      if (status == 'accepted') {
        // In-app notification
        await NotificationService.notifyApplicationAccepted(
          studentId: studentId,
          clubName: clubName,
          applicationId: docId,
        );
        // Push notification (pop-up on phone)
        await PushNotificationService.notifyApplicationAccepted(
          studentId: studentId,
          clubName: clubName,
        );
      } else if (status == 'rejected') {
        // In-app notification
        await NotificationService.notifyApplicationRejected(
          studentId: studentId,
          clubName: clubName,
          applicationId: docId,
        );
        // Push notification (pop-up on phone)
        await PushNotificationService.notifyApplicationRejected(
          studentId: studentId,
          clubName: clubName,
        );
      }
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Application ${status.toUpperCase()}'),
          backgroundColor: status == 'accepted' ? Colors.green : Colors.red,
        ),
      );
    }
  }
}

class _ApplicationCard extends StatelessWidget {
  final String docId;
  final Map<String, dynamic> data;
  final void Function(String) onDecision;

  const _ApplicationCard({
    required this.docId,
    required this.data,
    required this.onDecision,
  });

  @override
  Widget build(BuildContext context) {
    final status = data['status'] ?? 'pending';
    final isPending = status == 'pending';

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
                CircleAvatar(
                  backgroundColor: const Color(0xFF2E7D32).withOpacity(0.1),
                  child: Text(
                    (data['fullName'] ?? 'U')[0].toUpperCase(),
                    style: const TextStyle(color: Color(0xFF2E7D32), fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(data['fullName'] ?? 'Unknown',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      Text(data['email'] ?? '',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                    ],
                  ),
                ),
                _statusBadge(status),
              ],
            ),
            if ((data['skills'] ?? '').isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Skills: ${data['skills']}',
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
            ],
            if (data['aiScore'] != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.auto_awesome, size: 14, color: Colors.purple),
                  const SizedBox(width: 4),
                  Text('AI Score: ${data['aiScore']}',
                      style: const TextStyle(color: Colors.purple, fontSize: 12)),
                ],
              ),
            ],
            if (isPending) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => onDecision('rejected'),
                      icon: const Icon(Icons.close, size: 16),
                      label: const Text('Reject'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => onDecision('accepted'),
                      icon: const Icon(Icons.check, size: 16),
                      label: const Text('Accept'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2E7D32),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(String status) {
    Color color;
    switch (status) {
      case 'accepted':
        color = Colors.green;
        break;
      case 'rejected':
        color = Colors.red;
        break;
      default:
        color = Colors.orange;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
      child: Text(status.toUpperCase(),
          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}
