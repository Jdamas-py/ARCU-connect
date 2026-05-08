import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'club_details_page.dart';

class DiscoverClubsPage extends StatelessWidget {
  const DiscoverClubsPage({super.key});

  static const _clubTypeColors = {
    'fashion': Color(0xFF8B1A1A),
    'dance': Color(0xFFC0392B),
    'vocal': Color(0xFF8B1A1A),
    'music': Color(0xFFC0392B),
    'arts': Color(0xFF6A1B9A),
    'theater': Color(0xFF1565C0),
  };

  static const _clubTypeIcons = {
    'fashion': Icons.checkroom,
    'dance': Icons.music_note,
    'vocal': Icons.mic,
    'music': Icons.piano,
    'arts': Icons.palette,
    'theater': Icons.theater_comedy,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Discover Clubs'),
        backgroundColor: const Color(0xFF8B1A1A),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('clubs').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No clubs available'));
          }
          final clubs = snapshot.data!.docs;
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: clubs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final data = clubs[index].data() as Map<String, dynamic>;
              final clubType = data['clubType'] ?? '';
              final color = _clubTypeColors[clubType] ?? const Color(0xFF8B1A1A);
              final icon = _clubTypeIcons[clubType] ?? Icons.groups;
              final clubName = data['name'] ?? 'Unknown Club';
              final clubDescription = data['description'] ?? '';
              final imageUrl = data['imageUrl'] as String?;
              final memberCount = data['memberCount'] ?? 0;

              return Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => ClubDetailsPage(
                      clubName: clubName,
                      clubDescription: clubDescription,
                      clubId: int.tryParse(clubs[index].id) ?? 0,
                    ),
                  )),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        // Club image or icon
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: imageUrl != null && imageUrl.isNotEmpty
                              ? Image.network(
                                  imageUrl,
                                  width: 64,
                                  height: 64,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => _iconFallback(icon, color),
                                )
                              : _iconFallback(icon, color),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(clubName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold, fontSize: 16)),
                              if (clubDescription.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(clubDescription,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 12, color: Colors.grey.shade600)),
                              ],
                              const SizedBox(height: 6),
                              Row(children: [
                                Icon(Icons.people, size: 13, color: color),
                                const SizedBox(width: 4),
                                Text('$memberCount members',
                                    style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
                              ]),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right, color: Colors.grey.shade400),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _iconFallback(IconData icon, Color color) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 30),
    );
  }
}
