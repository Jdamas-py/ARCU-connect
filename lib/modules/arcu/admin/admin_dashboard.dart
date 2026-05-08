import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'applications_management_page.dart';
import 'clubs_management_page.dart';
import 'users_management_page.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ARCU Admin Dashboard'),
        backgroundColor: const Color(0xFF8B1538),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (mounted) {
                Navigator.of(context).pushReplacementNamed('/');
              }
            },
          ),
        ],
      ),
      body: Row(
        children: [
          // Sidebar
          NavigationRail(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
            backgroundColor: const Color(0xFFF5F7FA),
            selectedIconTheme: const IconThemeData(color: Color(0xFF8B1538)),
            selectedLabelTextStyle: const TextStyle(color: Color(0xFF8B1538)),
            labelType: NavigationRailLabelType.all,
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.dashboard),
                label: Text('Overview'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.assignment),
                label: Text('Applications'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.groups),
                label: Text('Clubs'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.people),
                label: Text('Users'),
              ),
            ],
          ),
          const VerticalDivider(thickness: 1, width: 1),
          // Main content
          Expanded(
            child: _buildContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    switch (_selectedIndex) {
      case 0:
        return _buildOverview();
      case 1:
        return const ApplicationsManagementPage();
      case 2:
        return const ClubsManagementPage();
      case 3:
        return const UsersManagementPage();
      default:
        return _buildOverview();
    }
  }

  Widget _buildOverview() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Dashboard Overview',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          // Stats Cards
          StreamBuilder<QuerySnapshot>(
            stream: _firestore.collection('applications').snapshots(),
            builder: (context, appSnapshot) {
              return StreamBuilder<QuerySnapshot>(
                stream: _firestore.collection('clubs').snapshots(),
                builder: (context, clubSnapshot) {
                  return StreamBuilder<QuerySnapshot>(
                    stream: _firestore.collection('users').snapshots(),
                    builder: (context, userSnapshot) {
                      final totalApps = appSnapshot.data?.docs.length ?? 0;
                      final pendingApps = appSnapshot.data?.docs
                              .where((doc) =>
                                  (doc.data() as Map)['status'] == 'pending')
                              .length ??
                          0;
                      final totalClubs = clubSnapshot.data?.docs.length ?? 0;
                      final totalUsers = userSnapshot.data?.docs.length ?? 0;

                      return Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: [
                          _StatCard(
                            title: 'Total Applications',
                            value: '$totalApps',
                            icon: Icons.assignment,
                            color: const Color(0xFF8B1538),
                          ),
                          _StatCard(
                            title: 'Pending Applications',
                            value: '$pendingApps',
                            icon: Icons.hourglass_empty,
                            color: Colors.orange,
                          ),
                          _StatCard(
                            title: 'Total Clubs',
                            value: '$totalClubs',
                            icon: Icons.groups,
                            color: const Color(0xFF8B1A1A),
                          ),
                          _StatCard(
                            title: 'Total Users',
                            value: '$totalUsers',
                            icon: Icons.people,
                            color: const Color(0xFFC0392B),
                          ),
                        ],
                      );
                    },
                  );
                },
              );
            },
          ),
          const SizedBox(height: 32),
          const Text(
            'Recent Applications',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('applications')
                .where('status', isEqualTo: 'pending')
                .limit(5)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text('No pending applications'),
                    ),
                  ),
                );
              }

              return Card(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: snapshot.data!.docs.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (context, index) {
                    final doc = snapshot.data!.docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    return ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFF8B1538),
                        child: Icon(Icons.person, color: Colors.white),
                      ),
                      title: Text(data['fullName'] ?? 'Unknown'),
                      subtitle: Text('Applied to ${data['clubName']}'),
                      trailing: const Chip(
                        label: Text('PENDING'),
                        backgroundColor: Colors.orange,
                        labelStyle: TextStyle(color: Colors.white),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250,
      padding: const EdgeInsets.all(24),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}
