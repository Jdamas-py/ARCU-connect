import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../screens/arcu_login_screen.dart';
import 'settings_page.dart';

class UserProfilePage extends StatelessWidget {
  const UserProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Not logged in')));
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('My Profile'),
        backgroundColor: const Color(0xFF8B1A1A),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: Color(0xFF8B1A1A)));
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Profile not found'));
          }
          final d = snapshot.data!.data() as Map<String, dynamic>;
          return _Body(uid: user.uid, d: d);
        },
      ),
    );
  }
}

class _Body extends StatelessWidget {
  final String uid;
  final Map<String, dynamic> d;
  const _Body({required this.uid, required this.d});

  ImageProvider? _pic(String url) {
    try {
      if (url.startsWith('data:image')) return MemoryImage(base64Decode(url.split(',').last));
      if (url.isNotEmpty) return NetworkImage(url);
    } catch (_) {}
    return null;
  }

  String _initials(String name) {
    final p = name.trim().split(' ');
    if (p.isEmpty) return 'U';
    if (p.length == 1) return p[0][0].toUpperCase();
    return '${p[0][0]}${p[p.length - 1][0]}'.toUpperCase();
  }

  String _date(dynamic ts) {
    if (ts == null) return 'Not available';
    try { final dt = (ts as Timestamp).toDate(); return '${dt.day}/${dt.month}/${dt.year}'; }
    catch (_) { return 'Not available'; }
  }

  @override
  Widget build(BuildContext context) {
    final picUrl = d['profilePicUrl'] ?? '';
    final picProvider = _pic(picUrl);
    final fullName = d['fullName'] ?? 'User';
    final studentNumber = d['studentNumber'] ?? '';
    final role = (d['role'] ?? 'student').toString().toUpperCase();

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // Header
        Container(
          color: const Color(0xFF8B1A1A),
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                ),
                child: CircleAvatar(
                  radius: 38,
                  backgroundColor: Colors.white24,
                  backgroundImage: picProvider,
                  child: picProvider == null
                      ? Text(_initials(fullName),
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white))
                      : null,
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(fullName,
                        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis),
                    if (studentNumber.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(studentNumber, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    ],
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white38),
                      ),
                      child: Text(role,
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.8)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _section('Personal Information', [
          _row(Icons.person, 'Full Name', d['fullName'] ?? 'Not set'),
          _row(Icons.cake, 'Age', (d['age'] ?? 'Not set').toString()),
          _row(Icons.school, 'Grade / Section', d['gradeSection'] ?? 'Not set'),
          _row(Icons.badge, 'Student Number', d['studentNumber'] ?? 'Not set'),
        ]),
        const SizedBox(height: 16),
        _section('Contact Information', [
          _row(Icons.email, 'Email', d['email'] ?? 'Not set'),
          _row(Icons.phone, 'Phone', d['phone'] ?? 'Not set'),
          _row(Icons.home, 'Address', d['address'] ?? 'Not set'),
        ]),
        const SizedBox(height: 16),
        _section('Account Information', [
          _row(Icons.admin_panel_settings, 'Role', d['role'] ?? 'student'),
          _row(Icons.calendar_today, 'Member Since', _date(d['createdAt'])),
        ]),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Talent DNA Profile',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF8B1A1A))),
              const SizedBox(height: 4),
              Text('AI-evaluated scores from your club applications',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600])),
              const SizedBox(height: 12),
              _TalentDNA(uid: uid),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              _actionBtn(context,
                icon: Icons.settings, label: 'Settings', color: const Color(0xFF8B1A1A),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage())),
              ),
              const SizedBox(height: 12),
              _actionBtn(context,
                icon: Icons.logout, label: 'Logout', color: Colors.red,
                onTap: () async {
                  await FirebaseAuth.instance.signOut();
                  if (context.mounted) {
                    Navigator.of(context).pushReplacement(
                        MaterialPageRoute(builder: (_) => const ARCULoginScreen()));
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 36),
      ],
    );
  }

  Widget _section(String title, List<Widget> rows) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF8B1A1A))),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 3))],
            ),
            child: Column(children: rows),
          ),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF8B1A1A).withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: const Color(0xFF8B1A1A), size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF2D3748))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionBtn(BuildContext context, {
    required IconData icon, required String label,
    required Color color, required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Row(children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 14),
          Expanded(child: Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: color))),
          Icon(Icons.arrow_forward_ios, size: 14, color: color),
        ]),
      ),
    );
  }
}

class _TalentDNA extends StatelessWidget {
  final String uid;
  const _TalentDNA({required this.uid});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('applications')
          .where('userId', isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data?.docs ?? [];
        final scored = docs.where((doc) {
          final d = doc.data() as Map<String, dynamic>;
          return d['scores'] != null && (d['scores']['totalScore'] ?? 0) > 0;
        }).toList();

        if (scored.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 3))],
            ),
            child: Column(children: [
              Icon(Icons.psychology_outlined, size: 44, color: Colors.grey[300]),
              const SizedBox(height: 10),
              Text('No scores yet', style: TextStyle(color: Colors.grey[500], fontSize: 14)),
              const SizedBox(height: 4),
              Text('Apply to a club to get evaluated',
                  style: TextStyle(color: Colors.grey[400], fontSize: 12), textAlign: TextAlign.center),
            ]),
          );
        }

        return Column(
          children: scored.map((doc) {
            final d = doc.data() as Map<String, dynamic>;
            final scores = d['scores'] as Map<String, dynamic>;
            final total = (scores['totalScore'] ?? 0).toDouble();
            final clubName = d['clubName'] ?? '';
            final breakdown = scores['breakdown'] as Map<String, dynamic>? ?? {};

            Color sc; String rl;
            if (total >= 85) { sc = Colors.green; rl = 'Highly Recommended'; }
            else if (total >= 70) { sc = Colors.blue; rl = 'Recommended'; }
            else if (total >= 55) { sc = Colors.orange; rl = 'Conditionally Recommended'; }
            else if (total >= 40) { sc = Colors.amber; rl = 'For Consideration'; }
            else { sc = Colors.red; rl = 'Not Recommended'; }

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: sc.withOpacity(0.3)),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 3))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(color: sc.withOpacity(0.1), borderRadius: BorderRadius.circular(9)),
                      child: Icon(Icons.psychology, color: sc, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(clubName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      Text(rl, style: TextStyle(color: sc, fontSize: 12, fontWeight: FontWeight.w600)),
                    ])),
                    Text(total.toStringAsFixed(1),
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: sc)),
                    Text('/100', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                  ]),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: total / 100,
                      backgroundColor: Colors.grey[200],
                      valueColor: AlwaysStoppedAnimation<Color>(sc),
                      minHeight: 7,
                    ),
                  ),
                  if (breakdown.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    const Divider(),
                    const SizedBox(height: 6),
                    Text('Score Breakdown',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600], fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    ...breakdown.entries.map((e) {
                      final val = (e.value ?? 0).toDouble();
                      final key = e.key.replaceAll('_', ' ').split(' ')
                          .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}').join(' ');
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Row(children: [
                          Expanded(child: Text(key, style: const TextStyle(fontSize: 12))),
                          SizedBox(
                            width: 110,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: val / 25,
                                backgroundColor: Colors.grey[200],
                                valueColor: AlwaysStoppedAnimation<Color>(sc.withOpacity(0.7)),
                                minHeight: 5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text('${val.toStringAsFixed(0)}/25',
                              style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                        ]),
                      );
                    }),
                  ],
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
