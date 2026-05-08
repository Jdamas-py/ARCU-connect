import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'services/cor_ocr_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:centralized_societree/modules/arcu/club_details_page.dart';
import 'package:centralized_societree/modules/arcu/discover_clubs_page.dart';
import 'package:centralized_societree/modules/arcu/my_applications_page.dart';
import 'package:centralized_societree/modules/arcu/settings_page.dart';
import 'package:centralized_societree/modules/arcu/notifications_page.dart';
import 'package:centralized_societree/modules/arcu/services/notification_service.dart';
import 'package:centralized_societree/modules/arcu/services/cor_schedule_service.dart';

class ModernHomePage extends StatefulWidget {
  const ModernHomePage({super.key});

  @override
  State<ModernHomePage> createState() => _ModernHomePageState();
}

class _ModernHomePageState extends State<ModernHomePage> {
  int _selectedIndex = 0;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: CustomScrollView(
        slivers: [
          // Modern App Bar
          SliverAppBar(
            expandedHeight: 240,
            floating: false,
            pinned: true,
            backgroundColor: const Color(0xFF8B1A1A),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Background Image
                  Image.asset(
                    'assets/images/arts_back.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF8B1A1A),
                              Color(0xFFC0392B),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  // Gradient Overlay
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.black.withOpacity(0.4),
                          const Color(0xFF8B1A1A).withOpacity(0.6),
                          const Color(0xFFC0392B).withOpacity(0.5),
                        ],
                      ),
                    ),
                  ),
                  // Logo and Welcome Message
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      child: StreamBuilder<DocumentSnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('users')
                            .doc(FirebaseAuth.instance.currentUser?.uid)
                            .snapshots(),
                        builder: (context, snap) {
                          final d = snap.data?.data() as Map<String, dynamic>? ?? {};
                          final name = d['fullName'] ?? 'Student';
                          final firstName = name.split(' ').first;
                          final picUrl = d['profilePicUrl'] ?? '';
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  // Profile avatar
                                  _buildAvatarFromUrl(picUrl, firstName.isNotEmpty ? firstName[0].toUpperCase() : 'S', 28),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Welcome back,',
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.85),
                                          fontSize: 13,
                                        ),
                                      ),
                                      Text(
                                        firstName,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.3),
                                  ),
                                ),
                                child: const Text(
                                  '🎭 Arts & Culture Organization',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              // Notification bell
              StreamBuilder<int>(
                stream: NotificationService.unreadCountStream(
                    FirebaseAuth.instance.currentUser?.uid ?? ''),
                builder: (context, snap) {
                  final count = snap.data ?? 0;
                  return Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: IconButton(
                      icon: Stack(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.notifications, color: Colors.white),
                          ),
                          if (count > 0)
                            Positioned(
                              right: 0,
                              top: 0,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  count > 9 ? '9+' : '$count',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                        ],
                      ),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const NotificationsPage()),
                      ),
                    ),
                  );
                },
              ),
              // Profile button
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.person, color: Colors.white),
                  ),
                  onPressed: () {
                    _showProfileMenu(context);
                  },
                ),
              ),
            ],
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Quick Stats
                  _buildQuickStats(),
                  const SizedBox(height: 24),

                  // Navigation Tabs
                  _buildNavigationTabs(),
                  const SizedBox(height: 24),

                  // Content based on selected tab
                  _buildSelectedContent(),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  void _showProfileMenu(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final userDoc = await _firestore.collection('users').doc(user.uid).get();
    final userData = userDoc.data() ?? {};
    final userName = userData['fullName'] ?? 'User';
    final userEmail = userData['email'] ?? user.email ?? 'No email';

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              CircleAvatar(
                radius: 40,
                backgroundColor: const Color(0xFF8B1A1A).withOpacity(0.1),
                backgroundImage: (userData['profilePicUrl'] ?? '').isNotEmpty
                    ? (() {
                        try {
                          final p = userData['profilePicUrl'] as String;
                          return p.startsWith('data:image')
                              ? MemoryImage(base64Decode(p.split(',').last)) as ImageProvider
                              : NetworkImage(p) as ImageProvider;
                        } catch (_) {
                          return null;
                        }
                      })()
                    : null,
                child: (userData['profilePicUrl'] ?? '').isEmpty
                    ? Text(
                        userName[0].toUpperCase(),
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF8B1A1A),
                        ),
                      )
                    : null,
              ),
              const SizedBox(height: 16),
              Text(
                userName,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                userEmail,
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 24),
              _buildProfileMenuItem(
                icon: Icons.person_outline,
                title: 'My Profile',
                onTap: () {
                  final nav = Navigator.of(context);
                  nav.pop();
                  nav.push(MaterialPageRoute(builder: (_) => UserProfilePage()));
                },
              ),
              _buildProfileMenuItem(
                icon: Icons.settings_outlined,
                title: 'Settings',
                onTap: () {
                  final nav = Navigator.of(context);
                  nav.pop();
                  nav.push(MaterialPageRoute(builder: (_) => const SettingsPage()));
                },
              ),
              _buildProfileMenuItem(
                icon: Icons.help_outline,
                title: 'Help & Support',
                onTap: () {
                  Navigator.pop(context);
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: Colors.transparent,
                    isScrollControlled: true,
                    builder: (_) => const _HelpSupportSheet(),
                  );
                },
              ),
              _buildProfileMenuItem(
                icon: Icons.logout,
                title: 'Logout',
                color: Colors.red,
                onTap: () {
                  Navigator.pop(context);
                  Navigator.of(context).pushReplacementNamed('/');
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) {
    return ListTile(
      leading: Icon(icon, color: color ?? const Color(0xFF8B1A1A)),
      title: Text(
        title,
        style: TextStyle(
          color: color ?? Colors.black87,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: Icon(
        Icons.arrow_forward_ios,
        size: 16,
        color: Colors.grey[400],
      ),
      onTap: onTap,
    );
  }

  Widget _buildQuickStats() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('clubs').snapshots(),
      builder: (context, clubSnapshot) {
        return StreamBuilder<QuerySnapshot>(
          stream: _firestore.collection('events').snapshots(),
          builder: (context, eventSnapshot) {
            return StreamBuilder<QuerySnapshot>(
              stream: _firestore.collection('users').snapshots(),
              builder: (context, userSnapshot) {
                final clubCount = clubSnapshot.data?.docs.length ?? 0;
                final eventCount = eventSnapshot.data?.docs.length ?? 0;
                
                // Calculate total members from all clubs
                int totalMembers = 0;
                if (clubSnapshot.hasData) {
                  for (var doc in clubSnapshot.data!.docs) {
                    final data = doc.data() as Map<String, dynamic>;
                    totalMembers += (data['memberCount'] as int?) ?? 0;
                  }
                }
                
                // If no members in clubs, show registered users count
                if (totalMembers == 0 && userSnapshot.hasData) {
                  totalMembers = userSnapshot.data!.docs.length;
                }
                
                return Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: Icons.groups,
                        value: '$clubCount',
                        label: 'Clubs',
                        color: const Color(0xFF8B1A1A),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.event,
                        value: '$eventCount',
                        label: 'Events',
                        color: const Color(0xFFC0392B),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.people,
                        value: totalMembers > 0 ? '$totalMembers' : '0',
                        label: 'Members',
                        color: const Color(0xFF8B1A1A),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildNavigationTabs() {
    final tabs = [
      {'label': 'Overview', 'icon': Icons.dashboard},
      {'label': 'Clubs', 'icon': Icons.groups},
      {'label': 'Events', 'icon': Icons.event},
      {'label': 'Smart Hub', 'icon': Icons.hub},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(tabs.length, (index) {
          final isSelected = _selectedIndex == index;
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () => setState(() => _selectedIndex = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  gradient: isSelected
                      ? const LinearGradient(
                          colors: [Color(0xFF8B1A1A), Color(0xFFC0392B)],
                        )
                      : null,
                  color: isSelected ? null : Colors.white,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: isSelected
                          ? const Color(0xFF8B1A1A).withOpacity(0.3)
                          : Colors.black.withOpacity(0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(
                      tabs[index]['icon'] as IconData,
                      color: isSelected ? Colors.white : Colors.grey[700],
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      tabs[index]['label'] as String,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.grey[700],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildSelectedContent() {
    switch (_selectedIndex) {
      case 0:
        return _buildOverview();
      case 1:
        return _buildClubsSection();
      case 2:
        return _buildEventsSection();
      case 3:
        return _buildSmartHub();
      default:
        return _buildOverview();
    }
  }

  Widget _buildOverview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // My Profile card
        StreamBuilder<DocumentSnapshot>(
          stream: _firestore
              .collection('users')
              .doc(FirebaseAuth.instance.currentUser?.uid)
              .snapshots(),
          builder: (context, snap) {
            final d = snap.data?.data() as Map<String, dynamic>? ?? {};
            final picUrl = d['profilePicUrl'] ?? '';
            final fullName = d['fullName'] ?? 'Student';
            final studentNumber = d['studentNumber'] ?? '';
            final gradeSection = d['gradeSection'] ?? '';
            final role = d['role'] ?? 'student';

            ImageProvider? picProvider;
            try {
              if (picUrl.startsWith('data:image')) {
                picProvider = MemoryImage(base64Decode(picUrl.split(',').last));
              } else if (picUrl.isNotEmpty) {
                picProvider = NetworkImage(picUrl);
              }
            } catch (_) {}

            final initials = fullName.isNotEmpty ? fullName[0].toUpperCase() : 'U';

            return GestureDetector(
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => UserProfilePage())),
              child: Container(
                margin: const EdgeInsets.only(bottom: 24),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF8B1A1A), Color(0xFFC0392B)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF8B1A1A).withOpacity(0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // Avatar
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2.5),
                      ),
                      child: CircleAvatar(
                        radius: 32,
                        backgroundColor: Colors.white24,
                        backgroundImage: picProvider,
                        child: picProvider == null
                            ? Text(initials,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ))
                            : null,
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(fullName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis),
                          if (studentNumber.isNotEmpty)
                            Text(studentNumber,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 13)),
                          if (gradeSection.isNotEmpty)
                            Text(gradeSection,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12)),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.white38),
                            ),
                            child: Text(
                              role.toString().toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Arrow
                    const Icon(Icons.arrow_forward_ios,
                        color: Colors.white70, size: 16),
                  ],
                ),
              ),
            );
          },
        ),
        const Text(
          'Latest Updates',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2D3748),
          ),
        ),
        const SizedBox(height: 16),
        _buildAnnouncementsSection(),
        const SizedBox(height: 24),
        const Text(
          'Featured Clubs',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2D3748),
          ),
        ),
        const SizedBox(height: 16),
        _buildFeaturedClubs(),
      ],
    );
  }

  Widget _buildAnnouncementsSection() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('announcements')
          .orderBy('createdAt', descending: true)
          .limit(3)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState('No announcements yet', Icons.campaign);
        }

        return Column(
          children: snapshot.data!.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return _buildAnnouncementCard(
              title: data['title'] ?? '',
              content: data['content'] ?? '',
              clubName: data['clubName'] ?? '',
              priority: data['priority'] ?? 'normal',
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildAnnouncementCard({
    required String title,
    required String content,
    required String clubName,
    required String priority,
  }) {
    final isHighPriority = priority == 'high';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isHighPriority
              ? const Color(0xFFE53E3E).withOpacity(0.3)
              : Colors.transparent,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isHighPriority
                      ? const Color(0xFFE53E3E).withOpacity(0.1)
                      : const Color(0xFF667EEA).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.campaign,
                  color: isHighPriority
                      ? const Color(0xFFE53E3E)
                      : const Color(0xFF667EEA),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2D3748),
                      ),
                    ),
                    Text(
                      clubName,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              if (isHighPriority)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE53E3E),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'URGENT',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            content,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[700],
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturedClubs() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('clubs').limit(4).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState('No clubs available', Icons.groups);
        }

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.85,
          ),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            final data = doc.data() as Map<String, dynamic>;
            return _buildClubCard(
              name: data['name'] ?? '',
              description: data['description'] ?? '',
              memberCount: data['memberCount'] ?? 0,
              clubType: data['clubType'] ?? '',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ClubDetailsPage(
                      clubId: int.tryParse(doc.id) ?? 0,
                      clubName: data['name'] ?? '',
                      clubDescription: data['description'] ?? '',
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildClubCard({
    required String name,
    required String description,
    required int memberCount,
    required String clubType,
    required VoidCallback onTap,
  }) {
    final colors = {
      'fashion': [const Color(0xFF8B1A1A), const Color(0xFFC0392B)],
      'dance': [const Color(0xFFC0392B), const Color(0xFF8B1A1A)],
      'vocal': [const Color(0xFF8B1A1A), const Color(0xFFC0392B)],
      'music': [const Color(0xFFC0392B), const Color(0xFF8B1A1A)],
    };

    final icons = {
      'fashion': Icons.checkroom,
      'dance': Icons.music_note,
      'vocal': Icons.mic,
      'music': Icons.piano,
    };

    final gradient = colors[clubType] ?? [const Color(0xFF8B1A1A), const Color(0xFFC0392B)];
    final icon = icons[clubType] ?? Icons.groups;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradient,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: gradient[0].withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const Spacer(),
              Text(
                name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: 12,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.people,
                    color: Colors.white.withOpacity(0.9),
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$memberCount members',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildClubsSection() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('clubs').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState('No clubs available', Icons.groups);
        }

        return Column(
          children: snapshot.data!.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return _buildClubListItem(
              name: data['name'] ?? '',
              description: data['description'] ?? '',
              memberCount: data['memberCount'] ?? 0,
              clubType: data['clubType'] ?? '',
              clubId: doc.id,
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildClubListItem({
    required String name,
    required String description,
    required int memberCount,
    required String clubType,
    required String clubId,
  }) {
    final icons = {
      'fashion': Icons.checkroom,
      'dance': Icons.music_note,
      'vocal': Icons.mic,
      'music': Icons.piano,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF8B1A1A).withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icons[clubType] ?? Icons.groups,
            color: const Color(0xFF8B1A1A),
          ),
        ),
        title: Text(
          name,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(description),
            const SizedBox(height: 4),
            Text(
              '$memberCount members',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
            ),
          ],
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ClubDetailsPage(
                clubId: int.tryParse(clubId) ?? 0,
                clubName: name,
                clubDescription: description,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEventsSection() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('events')
          .orderBy('date', descending: false)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState('No events scheduled', Icons.event);
        }

        return Column(
          children: snapshot.data!.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return _buildEventCard(
              title: data['title'] ?? '',
              description: data['description'] ?? '',
              date: data['date'] ?? '',
              time: data['time'] ?? '',
              location: data['location'] ?? '',
              clubName: data['clubName'] ?? '',
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildEventCard({
    required String title,
    required String description,
    required String date,
    required String time,
    required String location,
    required String clubName,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF8B1A1A), Color(0xFFC0392B)],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.event,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        clubName,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[700],
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildEventInfo(Icons.calendar_today, date),
                    const SizedBox(width: 16),
                    _buildEventInfo(Icons.access_time, time),
                  ],
                ),
                const SizedBox(height: 8),
                _buildEventInfo(Icons.location_on, location),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventInfo(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: const Color(0xFF8B1A1A)),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey[700],
          ),
        ),
      ],
    );
  }

  Widget _buildSmartHub() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF8B1A1A), Color(0xFFC0392B)]),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const Icon(Icons.hub, color: Colors.white, size: 28),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Smart Hub', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    Text('Personalized feed for your clubs', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        // All announcements feed (de-duplicated, sorted by date)
        StreamBuilder<QuerySnapshot>(
          stream: _firestore.collection('announcements').orderBy('createdAt', descending: true).snapshots(),
          builder: (context, annSnap) {
            return StreamBuilder<QuerySnapshot>(
              stream: _firestore.collection('events').orderBy('date', descending: false).snapshots(),
              builder: (context, evtSnap) {
                final List<Map<String, dynamic>> feed = [];

                // Add announcements
                for (final doc in annSnap.data?.docs ?? []) {
                  final d = doc.data() as Map<String, dynamic>;
                  feed.add({...d, '_type': 'announcement', '_id': doc.id});
                }
                // Add upcoming events
                for (final doc in evtSnap.data?.docs ?? []) {
                  final d = doc.data() as Map<String, dynamic>;
                  feed.add({...d, '_type': 'event', '_id': doc.id});
                }

                if (feed.isEmpty) {
                  return _buildEmptyState('No updates in your hub yet', Icons.hub);
                }

                return Column(
                  children: feed.map((item) {
                    final isAnn = item['_type'] == 'announcement';
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isAnn ? const Color(0xFF8B1A1A).withOpacity(0.15) : const Color(0xFFC0392B).withOpacity(0.15),
                        ),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 3))],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isAnn ? const Color(0xFF8B1A1A).withOpacity(0.1) : const Color(0xFFC0392B).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              isAnn ? Icons.campaign : Icons.event,
                              color: isAnn ? const Color(0xFF8B1A1A) : const Color(0xFFC0392B),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: isAnn ? const Color(0xFF8B1A1A).withOpacity(0.1) : const Color(0xFFC0392B).withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        isAnn ? 'ANNOUNCEMENT' : 'EVENT',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: isAnn ? const Color(0xFF8B1A1A) : const Color(0xFFC0392B),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    if ((item['clubName'] ?? '').isNotEmpty)
                                      Text(item['clubName'], style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item['title'] ?? '',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item['content'] ?? item['description'] ?? '',
                                  style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (!isAnn && (item['date'] ?? '').isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Icon(Icons.calendar_today, size: 12, color: Colors.grey[500]),
                                      const SizedBox(width: 4),
                                      Text(item['date'], style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                                      if ((item['location'] ?? '').isNotEmpty) ...[
                                        const SizedBox(width: 10),
                                        Icon(Icons.location_on, size: 12, color: Colors.grey[500]),
                                        const SizedBox(width: 4),
                                        Text(item['location'], style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                                      ],
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          Icon(icon, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(Icons.home, 'Home', true, () {}),
              _buildNavItem(Icons.explore, 'Discover', false, () {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const DiscoverClubsPage()));
              }),
              _buildNavItem(Icons.assignment, 'Applications', false, () {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const MyApplicationsPage()));
              }),
              _buildNavItem(Icons.settings, 'Settings', false, () {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const SettingsPage()));
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    IconData icon,
    String label,
    bool isActive,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: isActive
              ? const LinearGradient(
                  colors: [Color(0xFF8B1A1A), Color(0xFFC0392B)],
                )
              : null,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isActive ? Colors.white : Colors.grey[600],
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isActive ? Colors.white : Colors.grey[600],
                fontSize: 12,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarFromUrl(String picUrl, String fallbackInitial, double radius) {
    ImageProvider? provider;
    try {
      if (picUrl.startsWith('data:image')) {
        provider = MemoryImage(base64Decode(picUrl.split(',').last));
      } else if (picUrl.isNotEmpty) {
        provider = NetworkImage(picUrl);
      }
    } catch (_) {
      provider = null;
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: Colors.white,
      backgroundImage: provider,
      child: provider == null
          ? Text(
              fallbackInitial,
              style: TextStyle(
                fontSize: radius * 0.75,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF8B1A1A),
              ),
            )
          : null,
    );
  }

  Widget _buildInfoTile(String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// UserProfilePage — defined here to avoid import resolution issues
// ─────────────────────────────────────────────────────────────────────────────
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
          return _ProfileBody(uid: user.uid, d: d);
        },
      ),
    );
  }
}

class _ProfileBody extends StatefulWidget {
  final String uid;
  final Map<String, dynamic> d;
  const _ProfileBody({required this.uid, required this.d});

  @override
  State<_ProfileBody> createState() => _ProfileBodyState();
}

class _ProfileBodyState extends State<_ProfileBody> {
  bool _uploadingCOR = false;
  bool _updatingQR = false;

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
    try {
      final dt = (ts as Timestamp).toDate();
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return 'Not available';
    }
  }

  Future<void> _uploadCOR() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null || !mounted) return;

    setState(() => _uploadingCOR = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('Reading your COR with on-device OCR... ⏳'),
          duration: Duration(seconds: 20)),
    );

    final bytes = await picked.readAsBytes();
    final (slots, errorMsg) = await CORScheduleOCRService.parseCORWithOCR(bytes);

    if (!mounted) return;
    setState(() => _uploadingCOR = false);
    ScaffoldMessenger.of(context).clearSnackBars();

    if (slots.isNotEmpty) {
      await CORScheduleService.saveSchedule(widget.uid, slots);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Schedule saved! ${slots.length} class slots extracted ✅'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } else {
      // Show error + offer manual entry
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Could Not Read COR'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  errorMsg ?? 'The AI could not extract your schedule from the image.',
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Tips for a better photo:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 6),
                const Text('• Lay the COR flat on a table\n• Use good lighting\n• Make sure the schedule table is fully visible\n• Take the photo straight on, not at an angle',
                    style: TextStyle(fontSize: 12)),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Try Again'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _showManualScheduleEntry();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8B1A1A),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Enter Manually'),
              ),
            ],
          ),
        );
      }
    }
  }

  Future<void> _showManualScheduleEntry() async {
    final List<ClassSlot> manualSlots = [];
    final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final codeCtrl = TextEditingController();
          final titleCtrl = TextEditingController();
          String selectedDay = 'Monday';
          TimeOfDay startTime = const TimeOfDay(hour: 8, minute: 0);
          TimeOfDay endTime = const TimeOfDay(hour: 10, minute: 0);

          return AlertDialog(
            title: const Text('Enter Schedule Manually'),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (manualSlots.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Added (${manualSlots.length}):',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                            ...manualSlots.map((s) => Text(
                                  '${s.day} · ${s.timeLabel} · ${s.subjectCode}',
                                  style: const TextStyle(fontSize: 11),
                                )),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: codeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Subject Code (e.g. IT321)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Subject Title (optional)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: selectedDay,
                      decoration: const InputDecoration(
                          labelText: 'Day', border: OutlineInputBorder(), isDense: true),
                      items: days
                          .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                          .toList(),
                      onChanged: (v) => setDialogState(() => selectedDay = v ?? 'Monday'),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              final t = await showTimePicker(
                                  context: ctx, initialTime: startTime);
                              if (t != null) setDialogState(() => startTime = t);
                            },
                            child: Text('Start: ${startTime.format(ctx)}',
                                style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              final t = await showTimePicker(
                                  context: ctx, initialTime: endTime);
                              if (t != null) setDialogState(() => endTime = t);
                            },
                            child: Text('End: ${endTime.format(ctx)}',
                                style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          if (codeCtrl.text.trim().isEmpty) return;
                          final startMins = startTime.hour * 60 + startTime.minute;
                          final endMins = endTime.hour * 60 + endTime.minute;
                          setDialogState(() {
                            manualSlots.add(ClassSlot(
                              subjectCode: codeCtrl.text.trim().toUpperCase(),
                              subjectTitle: titleCtrl.text.trim(),
                              day: selectedDay,
                              startMinutes: startMins,
                              endMinutes: endMins,
                            ));
                          });
                          codeCtrl.clear();
                          titleCtrl.clear();
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Add This Slot'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: manualSlots.isEmpty
                    ? null
                    : () async {
                        Navigator.pop(ctx);
                        await CORScheduleService.saveSchedule(widget.uid, manualSlots);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Schedule saved! ${manualSlots.length} slots ✅'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8B1A1A),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Save Schedule'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _updateQRCode() async {
    // Import the scanner from login screen
    final scanned = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const _ProfileQRScanPage()),
    );
    if (scanned == null || !mounted) return;

    setState(() => _updatingQR = true);
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.uid)
          .update({'qrCode': scanned});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('QR code updated ✅'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _updatingQR = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final uid = widget.uid;
    final picUrl = d['profilePicUrl'] ?? '';
    final picProvider = _pic(picUrl);
    final fullName = d['fullName'] ?? 'User';
    final studentNumber = d['studentNumber'] ?? '';
    final role = (d['role'] ?? 'student').toString().toUpperCase();

    // Parse stored schedule
    final rawSchedule = d['classSchedule'] as List<dynamic>?;
    final slots = rawSchedule
            ?.map((e) => ClassSlot.fromMap(e as Map<String, dynamic>))
            .toList() ??
        [];

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // ── Header ──────────────────────────────────────────────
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
                          style: const TextStyle(
                              fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white))
                      : null,
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(fullName,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis),
                    if (studentNumber.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(studentNumber,
                          style: const TextStyle(color: Colors.white70, fontSize: 13)),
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
                          style: const TextStyle(
                              color: Colors.white, fontSize: 11,
                              fontWeight: FontWeight.w600, letterSpacing: 0.8)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        // ── Sections ────────────────────────────────────────────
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

        // ── School ID QR Code ────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('School ID QR Code',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF8B1A1A))),
              const SizedBox(height: 4),
              Text('Used for quick login — scan your school ID QR code',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600])),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: (d['qrCode'] ?? '').isNotEmpty
                        ? Colors.green.shade300
                        : Colors.grey.shade200,
                  ),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 3))
                  ],
                ),
                child: Row(
                  children: [
                    Icon(
                      (d['qrCode'] ?? '').isNotEmpty
                          ? Icons.qr_code
                          : Icons.qr_code_2,
                      color: (d['qrCode'] ?? '').isNotEmpty
                          ? Colors.green
                          : Colors.grey,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (d['qrCode'] ?? '').isNotEmpty
                                ? 'QR code linked ✅'
                                : 'No QR code linked yet',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: (d['qrCode'] ?? '').isNotEmpty
                                  ? Colors.green.shade700
                                  : Colors.grey.shade600,
                            ),
                          ),
                          Text(
                            (d['qrCode'] ?? '').isNotEmpty
                                ? 'You can scan your ID to log in quickly'
                                : 'Scan your school ID QR to enable quick login',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _updatingQR ? null : _updateQRCode,
                      icon: _updatingQR
                          ? const SizedBox(width: 14, height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.qr_code_scanner, size: 16),
                      label: Text(
                        (d['qrCode'] ?? '').isNotEmpty ? 'Update' : 'Scan QR',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ── Class Schedule (COR) ─────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Class Schedule',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF8B1A1A))),
              const SizedBox(height: 4),
              Text('Upload your COR so the app knows when you have class',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600])),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: slots.isNotEmpty ? Colors.green.shade300 : Colors.grey.shade200,
                  ),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 3))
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
                              color: slots.isNotEmpty ? Colors.green.shade700 : Colors.grey.shade600,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _uploadingCOR ? null : _uploadCOR,
                          icon: _uploadingCOR
                              ? const SizedBox(
                                  width: 14, height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.upload_file, size: 16),
                          label: Text(
                            slots.isNotEmpty ? 'Update COR' : 'Upload COR',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    if (slots.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      const Divider(height: 1),
                      const SizedBox(height: 10),
                      ...['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday']
                          .map((day) {
                        final daySlots = slots
                            .where((s) => s.day == day)
                            .toList()
                          ..sort((a, b) => a.startMinutes - b.startMinutes);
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
                              const SizedBox(height: 3),
                              ...daySlots.map((s) => Padding(
                                    padding: const EdgeInsets.only(left: 8, bottom: 2),
                                    child: Text(
                                      s.timeLabel,
                                      style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                                    ),
                                  )),
                            ],
                          ),
                        );
                      }),
                    ] else ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _uploadingCOR ? null : _uploadCOR,
                          icon: const Icon(Icons.upload_file),
                          label: const Text('Upload COR Photo'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF8B1A1A),
                            side: const BorderSide(color: Color(0xFF8B1A1A)),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _showManualScheduleEntry,
                          icon: const Icon(Icons.edit_calendar),
                          label: const Text('Enter Schedule Manually'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.grey.shade700,
                            side: BorderSide(color: Colors.grey.shade400),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Upload your COR photo or enter your schedule manually.',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Talent DNA Profile',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF8B1A1A))),
              const SizedBox(height: 4),
              Text('AI-evaluated scores from your club applications',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600])),
              const SizedBox(height: 12),
              _ProfileTalentDNA(uid: uid),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              _actionBtn(context,
                  icon: Icons.settings,
                  label: 'Settings',
                  color: const Color(0xFF8B1A1A),
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const SettingsPage()))),
              const SizedBox(height: 12),
              _actionBtn(context,
                  icon: Icons.logout,
                  label: 'Logout',
                  color: Colors.red,
                  onTap: () async {
                    await FirebaseAuth.instance.signOut();
                    if (context.mounted) {
                      Navigator.of(context).pushReplacementNamed('/');
                    }
                  }),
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
          Text(title,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF8B1A1A))),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 3))
              ],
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
                Text(value,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF2D3748))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionBtn(BuildContext context,
      {required IconData icon,
      required String label,
      required Color color,
      required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 6,
                offset: const Offset(0, 2))
          ],
        ),
        child: Row(children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 14),
          Expanded(
              child: Text(label,
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600, color: color))),
          Icon(Icons.arrow_forward_ios, size: 14, color: color),
        ]),
      ),
    );
  }
}

class _ProfileTalentDNA extends StatelessWidget {
  final String uid;
  const _ProfileTalentDNA({required this.uid});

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
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 3))
              ],
            ),
            child: Column(children: [
              Icon(Icons.psychology_outlined, size: 44, color: Colors.grey[300]),
              const SizedBox(height: 10),
              Text('No scores yet', style: TextStyle(color: Colors.grey[500], fontSize: 14)),
              const SizedBox(height: 4),
              Text('Apply to a club to get evaluated',
                  style: TextStyle(color: Colors.grey[400], fontSize: 12),
                  textAlign: TextAlign.center),
            ]),
          );
        }

        return Column(
          children: scored.map((doc) {
            final d = doc.data() as Map<String, dynamic>;
            final scores = d['scores'] as Map<String, dynamic>;
            final total = (scores['totalScore'] ?? 0).toDouble();
            final clubName = d['clubName'] ?? '';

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
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: sc.withOpacity(0.3)),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 3))
                ],
              ),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                      color: sc.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(9)),
                  child: Icon(Icons.psychology, color: sc, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(clubName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    Text(rl,
                        style: TextStyle(
                            color: sc, fontSize: 12, fontWeight: FontWeight.w600)),
                  ]),
                ),
                Text(total.toStringAsFixed(1),
                    style: TextStyle(
                        fontSize: 26, fontWeight: FontWeight.bold, color: sc)),
                Text('/100', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
              ]),
            );
          }).toList(),
        );
      },
    );
  }
}

// ── QR Scan Page (for profile QR update) ─────────────────────────────────────
class _ProfileQRScanPage extends StatefulWidget {
  const _ProfileQRScanPage();
  @override
  State<_ProfileQRScanPage> createState() => _ProfileQRScanPageState();
}

class _ProfileQRScanPageState extends State<_ProfileQRScanPage> {
  final MobileScannerController _controller = MobileScannerController();
  bool _scanned = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_scanned) return;
    final value = capture.barcodes.firstOrNull?.rawValue;
    if (value != null && value.isNotEmpty) {
      _scanned = true;
      _controller.stop();
      Navigator.pop(context, value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Scan Your School ID QR'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () => _controller.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(controller: _controller, onDetect: _onDetect),
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF8B1A1A), width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          Positioned(
            bottom: 60, left: 0, right: 0,
            child: Text(
              'Point the camera at the QR code\non your school ID',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Help & Support Sheet ──────────────────────────────────────────────────────
class _HelpSupportSheet extends StatelessWidget {
  const _HelpSupportSheet();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text('Help & Support',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('ARCU Connect — Arts & Culture Organization',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
              const SizedBox(height: 24),

              _faqItem('How do I join a club?',
                  'Go to the Clubs tab, tap on a club you\'re interested in, then tap "Join this club". Fill in your skills and submit your application. The club admin will review it.'),
              _faqItem('How do I check my application status?',
                  'Tap the person icon on the top right → My Profile, or go to the Applications section. You\'ll see the status of each application (Pending, Shortlisted, Accepted, Rejected).'),
              _faqItem('What is the two-round audition process?',
                  'Round 1: Submit your application with a photo or video. The admin reviews it and may shortlist you for a Face-to-Face (F2F) audition.\n\nRound 2: Attend the F2F audition in person. The admin will rate your performance and make the final decision.'),
              _faqItem('How do I use QR login?',
                  'On the login screen, tap "Scan ID to Login" and point your camera at the QR code on your school ID. Your email will be auto-filled — just enter your password to continue.'),
              _faqItem('How do I upload my class schedule (COR)?',
                  'Go to your Profile → scroll down to "Class Schedule" → tap "Upload COR Photo". Take a clear photo of your Certificate of Registration and the app will extract your schedule automatically.'),
              _faqItem('Why do I need to upload my COR?',
                  'Your class schedule helps club admins check which members are available when scheduling events or training sessions. It\'s optional but recommended.'),
              _faqItem('I forgot my password. What do I do?',
                  'Go to Settings → Change Password. You\'ll need your current password to set a new one. If you\'ve forgotten it completely, contact your system administrator.'),
              _faqItem('How do I turn off notifications?',
                  'Go to Settings → Notification Settings. You can toggle off announcements, events, or application updates individually.'),

              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF8B1A1A).withOpacity(0.05),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF8B1A1A).withOpacity(0.15)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Still need help?',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 6),
                    Text(
                      'Contact your club administrator or the ARCU Connect system admin for assistance.',
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade700, height: 1.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _faqItem(String question, String answer) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Theme(
        data: ThemeData(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 12),
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF8B1A1A).withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.help_outline, color: Color(0xFF8B1A1A), size: 18),
          ),
          title: Text(question,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          children: [
            Text(answer,
                style: TextStyle(
                    fontSize: 13, color: Colors.grey.shade700, height: 1.5)),
          ],
        ),
      ),
    );
  }
}
