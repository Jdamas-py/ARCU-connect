import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'score_application_page.dart';

class ApplicationsManagementPage extends StatefulWidget {
  const ApplicationsManagementPage({super.key});

  @override
  State<ApplicationsManagementPage> createState() =>
      _ApplicationsManagementPageState();
}

class _ApplicationsManagementPageState
    extends State<ApplicationsManagementPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _filterStatus = 'all';

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'pending':
      default:
        return Colors.orange;
    }
  }

  Future<void> _updateApplicationStatus(
      String docId, String status, String clubName, int clubId) async {
    try {
      await _firestore.collection('applications').doc(docId).update({
        'status': status,
      });

      // If approved, increment club member count
      if (status == 'approved') {
        final clubDocs = await _firestore
            .collection('clubs')
            .where('name', isEqualTo: clubName)
            .get();

        if (clubDocs.docs.isNotEmpty) {
          await clubDocs.docs.first.reference.update({
            'memberCount': FieldValue.increment(1),
          });
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Application $status'),
            backgroundColor: _getStatusColor(status),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Filter bar
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.grey[100],
          child: Row(
            children: [
              const Text('Filter: ', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(width: 16),
              ChoiceChip(
                label: const Text('All'),
                selected: _filterStatus == 'all',
                onSelected: (selected) {
                  if (selected) setState(() => _filterStatus = 'all');
                },
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Pending'),
                selected: _filterStatus == 'pending',
                selectedColor: Colors.orange[100],
                onSelected: (selected) {
                  if (selected) setState(() => _filterStatus = 'pending');
                },
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Approved'),
                selected: _filterStatus == 'approved',
                selectedColor: Colors.green[100],
                onSelected: (selected) {
                  if (selected) setState(() => _filterStatus = 'approved');
                },
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Rejected'),
                selected: _filterStatus == 'rejected',
                selectedColor: Colors.red[100],
                onSelected: (selected) {
                  if (selected) setState(() => _filterStatus = 'rejected');
                },
              ),
            ],
          ),
        ),
        // Applications list
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _filterStatus == 'all'
                ? _firestore.collection('applications').snapshots()
                : _firestore
                    .collection('applications')
                    .where('status', isEqualTo: _filterStatus)
                    .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text('No applications found'));
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: snapshot.data!.docs.length,
                itemBuilder: (context, index) {
                  final doc = snapshot.data!.docs[index];
                  final data = doc.data() as Map<String, dynamic>;
                  final status = data['status'] ?? 'pending';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ExpansionTile(
                      leading: CircleAvatar(
                        backgroundColor: _getStatusColor(status).withOpacity(0.2),
                        child: Icon(_getStatusIcon(status), color: _getStatusColor(status)),
                      ),
                      title: Text(
                        data['fullName'] ?? 'Unknown',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text('${data['clubName']} - ${data['studentNumber']}'),
                      trailing: Chip(
                        label: Text(status.toUpperCase()),
                        backgroundColor: _getStatusColor(status).withOpacity(0.2),
                        labelStyle: TextStyle(color: _getStatusColor(status)),
                      ),
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildInfoRow('Email', data['email'] ?? 'N/A'),
                              _buildInfoRow('Phone', data['phone'] ?? 'N/A'),
                              _buildInfoRow('Skills', data['skills'] ?? 'N/A'),
                              if (data['videoUrl'] != null)
                                _buildInfoRow('Video', data['videoUrl']),
                              
                              // Show AI Scores if available
                              if (data['scores'] != null) ...[
                                const SizedBox(height: 16),
                                const Divider(),
                                const SizedBox(height: 8),
                                _buildScoresSection(data['scores'], data['aiAnalysis']),
                              ],
                              
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  // Score button
                                  ElevatedButton.icon(
                                    onPressed: () async {
                                      final result = await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => ScoreApplicationPage(
                                            applicationId: doc.id,
                                            applicationData: data,
                                          ),
                                        ),
                                      );
                                      if (result == true) {
                                        // Refresh handled by StreamBuilder
                                      }
                                    },
                                    icon: const Icon(Icons.star),
                                    label: Text(data['scores'] != null ? 'Edit Score' : 'Score'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF8B1538),
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (status == 'pending') ...[
                                    ElevatedButton.icon(
                                      onPressed: () => _updateApplicationStatus(
                                        doc.id,
                                        'approved',
                                        data['clubName'],
                                        data['clubId'] ?? 0,
                                      ),
                                      icon: const Icon(Icons.check),
                                      label: const Text('Approve'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                        foregroundColor: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    ElevatedButton.icon(
                                      onPressed: () => _updateApplicationStatus(
                                        doc.id,
                                        'rejected',
                                        data['clubName'],
                                        data['clubId'] ?? 0,
                                      ),
                                      icon: const Icon(Icons.close),
                                      label: const Text('Reject'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.red,
                                        foregroundColor: Colors.white,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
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

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Icons.check_circle;
      case 'rejected':
        return Icons.cancel;
      case 'pending':
      default:
        return Icons.hourglass_empty;
    }
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildScoresSection(Map<String, dynamic> scores, Map<String, dynamic>? aiAnalysis) {
    final totalScore = scores['totalScore'] ?? 0.0;
    final recommendation = aiAnalysis?['recommendation'] ?? 'Not scored';
    
    Color recommendationColor;
    switch (recommendation) {
      case 'Highly Recommended':
        recommendationColor = Colors.green;
        break;
      case 'Recommended':
        recommendationColor = Colors.blue;
        break;
      case 'Conditionally Recommended':
        recommendationColor = Colors.orange;
        break;
      case 'For Consideration':
        recommendationColor = Colors.amber;
        break;
      default:
        recommendationColor = Colors.red;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.psychology, color: Color(0xFF8B1538), size: 20),
              const SizedBox(width: 8),
              const Text(
                'AI Evaluation',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total Score:'),
              Text(
                '${totalScore.toStringAsFixed(1)}/100',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: Color(0xFF8B1538),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Recommendation:'),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: recommendationColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: recommendationColor),
                ),
                child: Text(
                  recommendation,
                  style: TextStyle(
                    color: recommendationColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          if (aiAnalysis?['percentile'] != null) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Ranking:'),
                Text(
                  'Top ${aiAnalysis!['percentile']}% (Rank ${aiAnalysis['rank']}/${aiAnalysis['total']})',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
