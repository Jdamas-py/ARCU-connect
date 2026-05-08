import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import '../../screens/arcu_login_screen.dart';
import 'settings_page.dart';
import 'services/cor_schedule_service.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  final _picker = ImagePicker();
  bool _uploadingCOR = false;

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    if (user == null) {
      return Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const ARCULoginScreen())),
            child: const Text('Login'))));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: StreamBuilder<DocumentSnapshot>(
        stream: _firestore.collection('users').doc(user.uid).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF8B1A1A)));
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Profile not found'));
          }
          final d = snapshot.data!.data() as Map<String, dynamic>;
          return _buildBody(context, user.uid, d);
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, String uid, Map<String, dynamic> d) {
    final picUrl = d['profilePicUrl'] ?? '';
    ImageProvider? picProvider;
    try {
      if (picUrl.startsWith('data:image')) {
        picProvider = MemoryImage(base64Decode(picUrl.split(',').last));
      } else if (picUrl.isNotEmpty) {
        picProvider = NetworkImage(picUrl);
      }
    } catch (_) {}

    final initials = _getInitials(d['fullName'] ?? 'User');

    return CustomScrollView(
      slivers: [
        // ── App bar ──────────────────────────────────────────────
        SliverAppBar(
          pinned: true,
          backgroundColor: const Color(0xFF8B1A1A),
          foregroundColor: Colors.white,
          title: const Text('My Profile', style: TextStyle(fontWeight: FontWeight.bold)),
          expandedHeight: 0,
        ),

        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Profile card (replaces the broken header) ────────
              Container(
                color: const Color(0xFF8B1A1A),
                padding: const EdgeInsets.only(bottom: 24),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 20),
                      // Avatar with white border ring
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.25),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: CircleAvatar(
                          radius: 44,
                          backgroundColor: Colors.white24,
                          backgroundImage: picProvider,
                          child: picProvider == null
                              ? Text(initials,
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ))
                              : null,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        d['fullName'] ?? 'User',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      if ((d['studentNumber'] ?? '').isNotEmpty)
                        Text(
                          d['studentNumber'],
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      const SizedBox(height: 8),
                      // Role chip
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white38),
                        ),
                        child: Text(
                          (d['role'] ?? 'student').toString().toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Content ─────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle('Personal Information'),
                    const SizedBox(height: 12),
                    _buildInfoCard([
                      _buildInfoRow(Icons.person, 'Full Name', d['fullName'] ?? 'Not set'),
                      _buildInfoRow(Icons.cake, 'Age', (d['age'] ?? 'Not set').toString()),
                      _buildInfoRow(Icons.school, 'Grade/Section', d['gradeSection'] ?? 'Not set'),
                      _buildInfoRow(Icons.badge, 'Student Number', d['studentNumber'] ?? 'Not set'),
                    ]),
                    const SizedBox(height: 20),
                    _buildSectionTitle('Contact Information'),
                    const SizedBox(height: 12),
                    _buildInfoCard([
                      _buildInfoRow(Icons.email, 'Email', d['email'] ?? 'Not set'),
                      _buildInfoRow(Icons.phone, 'Phone', d['phone'] ?? 'Not set'),
                      _buildInfoRow(Icons.home, 'Address', d['address'] ?? 'Not set'),
                    ]),
                    const SizedBox(height: 20),
                    _buildSectionTitle('Account Information'),
                    const SizedBox(height: 12),
                    _buildInfoCard([
                      _buildInfoRow(Icons.admin_panel_settings, 'Role', d['role'] ?? 'student'),
                      _buildInfoRow(Icons.calendar_today, 'Member Since', _formatDate(d['createdAt'])),
                    ]),
                    const SizedBox(height: 20),
                    _buildSectionTitle('Talent DNA Profile'),
                    const SizedBox(height: 6),
                    Text('Your AI-evaluated scores from club applications',
                        style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                    const SizedBox(height: 12),
                    _buildTalentDNA(uid),
                    const SizedBox(height: 28),
                    _buildSectionTitle('Class Schedule'),
                    const SizedBox(height: 6),
                    Text('Used to check your availability for club events',
                        style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                    const SizedBox(height: 12),
                    _buildScheduleSection(uid, d),
                    const SizedBox(height: 28),
                    _buildActionButton(
                      icon: Icons.settings,
                      label: 'Settings',
                      color: const Color(0xFF8B1A1A),
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const SettingsPage())),
                    ),
                    const SizedBox(height: 12),
                    _buildActionButton(
                      icon: Icons.logout,
                      label: 'Logout',
                      color: Colors.red,
                      onTap: () async {
                        await _auth.signOut();
                        if (mounted) {
                          Navigator.of(context).pushReplacement(
                              MaterialPageRoute(builder: (_) => const ARCULoginScreen()));
                        }
                      },
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildScheduleSection(String uid, Map<String, dynamic> d) {
    final rawSchedule = d['classSchedule'] as List<dynamic>?;
    final slots = rawSchedule
            ?.map((e) => ClassSlot.fromMap(e as Map<String, dynamic>))
            .toList() ??
        [];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                slots.isNotEmpty ? Icons.check_circle : Icons.calendar_month,
                color: slots.isNotEmpty ? Colors.green : Colors.grey,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  slots.isNotEmpty
                      ? '${slots.length} class slots on file'
                      : 'No schedule uploaded yet',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: slots.isNotEmpty ? Colors.green : Colors.grey.shade600,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _uploadingCOR ? null : () => _uploadCOR(uid),
                icon: _uploadingCOR
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.upload_file, size: 16),
                label: Text(slots.isNotEmpty ? 'Update COR' : 'Upload COR',
                    style: const TextStyle(fontSize: 12)),
              ),
            ],
          ),
          if (slots.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 10),
            // Group by day
            ...['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday']
                .map((day) {
              final daySlots = slots.where((s) => s.day == day).toList();
              if (daySlots.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(day,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF8B1A1A))),
                    const SizedBox(height: 4),
                    ...daySlots.map((s) => Padding(
                          padding: const EdgeInsets.only(left: 8, bottom: 2),
                          child: Text(
                            '${s.subjectCode}  ${s.timeLabel}',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey.shade700),
                          ),
                        )),
                  ],
                ),
              );
            }),
          ] else ...[
            const SizedBox(height: 8),
            Text(
              'Upload a photo of your COR and the AI will extract your class schedule automatically.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _uploadCOR(String uid) async {
    final picked = await _picker.pickImage(
        source: ImageSource.gallery, imageQuality: 85);
    if (picked == null || !mounted) return;

    setState(() => _uploadingCOR = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('Reading your COR with AI... ⏳'),
          duration: Duration(seconds: 15)),
    );

    final bytes = await picked.readAsBytes();
    final slots = await CORScheduleService.parseCORImage(bytes);

    if (!mounted) return;
    setState(() => _uploadingCOR = false);
    ScaffoldMessenger.of(context).clearSnackBars();

    if (slots.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not read schedule. Try a clearer photo.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    await CORScheduleService.saveSchedule(uid, slots);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Schedule updated! ${slots.length} class slots saved ✅'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Widget _buildTalentDNA(String userId) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('applications')
          .where('userId', isEqualTo: userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data?.docs ?? [];
        final scored = docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return data['scores'] != null && (data['scores']['totalScore'] ?? 0) > 0;
        }).toList();

        if (scored.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Column(children: [
              Icon(Icons.psychology_outlined, size: 48, color: Colors.grey[300]),
              const SizedBox(height: 12),
              Text('No scores yet', style: TextStyle(color: Colors.grey[500], fontSize: 15)),
              const SizedBox(height: 4),
              Text('Apply to a club to get your Talent DNA evaluated',
                  style: TextStyle(color: Colors.grey[400], fontSize: 12),
                  textAlign: TextAlign.center),
            ]),
          );
        }

        return Column(
          children: scored.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final scores = data['scores'] as Map<String, dynamic>;
            final total = (scores['totalScore'] ?? 0).toDouble();
            final clubName = data['clubName'] ?? '';
            final breakdown = scores['breakdown'] as Map<String, dynamic>? ?? {};

            Color sc;
            String rl;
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
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: sc.withOpacity(0.3)),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: sc.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                      child: Icon(Icons.psychology, color: sc, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(clubName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text(rl, style: TextStyle(color: sc, fontSize: 12, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                    Text(total.toStringAsFixed(1),
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: sc)),
                    Text('/100', style: TextStyle(fontSize: 13, color: Colors.grey[500])),
                  ]),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: total / 100,
                      backgroundColor: Colors.grey[200],
                      valueColor: AlwaysStoppedAnimation<Color>(sc),
                      minHeight: 8,
                    ),
                  ),
                  if (breakdown.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 8),
                    Text('Score Breakdown',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600], fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    ...breakdown.entries.map((e) {
                      final val = (e.value ?? 0).toDouble();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(children: [
                          Expanded(child: Text(_fmtKey(e.key), style: const TextStyle(fontSize: 12))),
                          SizedBox(
                            width: 120,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: val / 25,
                                backgroundColor: Colors.grey[200],
                                valueColor: AlwaysStoppedAnimation<Color>(sc.withOpacity(0.7)),
                                minHeight: 6,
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

  String _fmtKey(String k) => k
      .replaceAll('_', ' ')
      .split(' ')
      .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');

  Widget _buildSectionTitle(String t) => Text(t,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF8B1A1A)));

  Widget _buildInfoCard(List<Widget> children) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(children: children),
      );

  Widget _buildInfoRow(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF8B1A1A).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: const Color(0xFF8B1A1A), size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
              const SizedBox(height: 4),
              Text(value,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF2D3748))),
            ]),
          ),
        ]),
      );

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withOpacity(0.3)),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: Row(children: [
            Icon(icon, color: color),
            const SizedBox(width: 16),
            Expanded(child: Text(label,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: color))),
            Icon(Icons.arrow_forward_ios, size: 16, color: color),
          ]),
        ),
      );

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[parts.length - 1][0]}'.toUpperCase();
  }

  String _formatDate(dynamic ts) {
    if (ts == null) return 'Not available';
    try {
      final d = (ts as Timestamp).toDate();
      return '${d.day}/${d.month}/${d.year}';
    } catch (e) {
      return 'Not available';
    }
  }
}
