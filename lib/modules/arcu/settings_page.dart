import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  final _picker = ImagePicker();

  bool _isLoading = false;

  // Resize to 150x150 and return raw PNG bytes — keeps it tiny
  Future<Uint8List> _resizeImage(Uint8List raw) async {
    final codec = await ui.instantiateImageCodec(raw, targetWidth: 150, targetHeight: 150);
    final frame = await codec.getNextFrame();
    final byteData = await frame.image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  Future<void> _changeProfilePicture() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    setState(() => _isLoading = true);
    try {
      final uid = _auth.currentUser!.uid;
      final raw = await picked.readAsBytes();
      final small = await _resizeImage(raw);
      // Store as base64 in Firestore (Firebase Storage requires Blaze plan)
      final base64Str = 'data:image/png;base64,${base64Encode(small)}';
      await _firestore.collection('users').doc(uid).update({'profilePicUrl': base64Str});
      if (mounted) _showSnack('Profile picture updated!', Colors.green);
    } catch (e) {
      if (mounted) _showSnack('Error: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _changePassword() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final email = user.email ?? '';

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Change Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'We\'ll send a password reset link to your registered email address.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF8B1A1A).withOpacity(0.05),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF8B1A1A).withOpacity(0.2)),
              ),
              child: Row(children: [
                const Icon(Icons.email_outlined, color: Color(0xFF8B1A1A), size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(email,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14))),
              ]),
            ),
            const SizedBox(height: 10),
            Text(
              'Check your inbox and follow the link to set a new password.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8B1A1A),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Send Reset Email'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isLoading = true);
    try {
      await _auth.sendPasswordResetEmail(email: email);
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Row(children: [
              Icon(Icons.mark_email_read, color: Colors.green),
              SizedBox(width: 8),
              Text('Email Sent'),
            ]),
            content: Text(
              'A password reset link has been sent to:\n\n$email\n\nCheck your inbox (and spam folder) and follow the link.',
              style: const TextStyle(fontSize: 13),
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8B1A1A),
                  foregroundColor: Colors.white,
                ),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) _showSnack('Error: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _editProfile() async {
    final uid = _auth.currentUser!.uid;
    final doc = await _firestore.collection('users').doc(uid).get();
    final d = doc.data() ?? {};

    final nameCtrl = TextEditingController(text: d['fullName'] ?? '');
    final phoneCtrl = TextEditingController(text: d['phone'] ?? '');
    final addressCtrl = TextEditingController(text: d['address'] ?? '');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Edit Profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dialogField(nameCtrl, 'Full Name'),
              const SizedBox(height: 12),
              _dialogField(phoneCtrl, 'Phone Number', type: TextInputType.phone),
              const SizedBox(height: 12),
              _dialogField(addressCtrl, 'Address', maxLines: 2),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8B1A1A),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              setState(() => _isLoading = true);
              try {
                await _firestore.collection('users').doc(uid).update({
                  'fullName': nameCtrl.text.trim(),
                  'phone': phoneCtrl.text.trim(),
                  'address': addressCtrl.text.trim(),
                });
                if (mounted) _showSnack('Profile updated!', Colors.green);
              } catch (e) {
                if (mounted) _showSnack('Error: $e', Colors.red);
              } finally {
                if (mounted) setState(() => _isLoading = false);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _showNotificationSettings() async {
    final uid = _auth.currentUser!.uid;
    final doc = await _firestore.collection('users').doc(uid).get();
    final d = doc.data() ?? {};
    bool announcements = d['notifAnnouncements'] ?? true;
    bool events = d['notifEvents'] ?? true;
    bool applications = d['notifApplications'] ?? true;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Notification Preferences'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                title: const Text('Announcements'),
                value: announcements,
                activeColor: const Color(0xFF8B1A1A),
                onChanged: (v) => setS(() => announcements = v),
              ),
              SwitchListTile(
                title: const Text('Events'),
                value: events,
                activeColor: const Color(0xFF8B1A1A),
                onChanged: (v) => setS(() => events = v),
              ),
              SwitchListTile(
                title: const Text('Application Updates'),
                value: applications,
                activeColor: const Color(0xFF8B1A1A),
                onChanged: (v) => setS(() => applications = v),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF8B1A1A),
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                await _firestore.collection('users').doc(uid).update({
                  'notifAnnouncements': announcements,
                  'notifEvents': events,
                  'notifApplications': applications,
                });
                if (mounted) _showSnack('Notification preferences saved!', Colors.green);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  Widget _dialogField(TextEditingController ctrl, String label,
      {bool obscure = false, TextInputType? type, int maxLines = 1}) {
    return TextField(
      controller: ctrl,
      obscureText: obscure,
      keyboardType: type,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF8B1A1A), width: 2),
        ),
      ),
    );
  }

  // Build avatar — handles both base64 data URIs and regular http URLs
  Widget _buildAvatar(String picUrl, String name, double radius) {
    ImageProvider? provider;
    if (picUrl.startsWith('data:image')) {
      final b64 = picUrl.split(',').last;
      provider = MemoryImage(base64Decode(b64));
    } else if (picUrl.isNotEmpty) {
      provider = NetworkImage(picUrl);
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFF8B1A1A).withOpacity(0.1),
      backgroundImage: provider,
      child: provider == null
          ? Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'S',
              style: TextStyle(
                fontSize: radius * 0.7,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF8B1A1A),
              ),
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = _auth.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: const Color(0xFF8B1A1A),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF8B1A1A)))
          : StreamBuilder<DocumentSnapshot>(
              stream: _firestore.collection('users').doc(uid).snapshots(),
              builder: (context, snap) {
                final d = snap.data?.data() as Map<String, dynamic>? ?? {};
                final picUrl = d['profilePicUrl'] ?? '';
                final name = d['fullName'] ?? 'Student';

                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Center(
                      child: Stack(
                        children: [
                          _buildAvatar(picUrl, name, 56),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: GestureDetector(
                              onTap: _changeProfilePicture,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF8B1A1A),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.camera_alt,
                                    color: Colors.white, size: 18),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(name,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 28),

                    _sectionTitle('Account'),
                    _settingsTile(
                      icon: Icons.person_outline,
                      title: 'Edit Profile',
                      subtitle: 'Update your name, phone, address',
                      onTap: _editProfile,
                    ),
                    _settingsTile(
                      icon: Icons.lock_outline,
                      title: 'Change Password',
                      subtitle: 'Send a reset link to your email',
                      onTap: _changePassword,
                    ),
                    _settingsTile(
                      icon: Icons.image_outlined,
                      title: 'Change Profile Picture',
                      subtitle: 'Upload a new photo from gallery',
                      onTap: _changeProfilePicture,
                    ),
                    const SizedBox(height: 16),

                    _sectionTitle('Preferences'),
                    _settingsTile(
                      icon: Icons.notifications_outlined,
                      title: 'Notification Settings',
                      subtitle: 'Manage what you get notified about',
                      onTap: _showNotificationSettings,
                    ),
                    const SizedBox(height: 16),

                    _sectionTitle('About'),
                    _settingsTile(
                      icon: Icons.info_outline,
                      title: 'App Version',
                      subtitle: 'ARCU Connect v1.0.0',
                      onTap: null,
                    ),
                    _settingsTile(
                      icon: Icons.privacy_tip_outlined,
                      title: 'Privacy Policy',
                      subtitle: 'How we handle your data',
                      onTap: () => showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          title: const Text('Privacy Policy'),
                          content: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _privacySection('Data We Collect',
                                    'We collect your name, email, student number, grade/section, phone number, address, and profile picture to create and manage your account.'),
                                _privacySection('How We Use Your Data',
                                    'Your information is used to:\n• Manage your club applications\n• Send notifications about club events and announcements\n• Allow club administrators to review your application\n• Enable quick login via your school ID QR code'),
                                _privacySection('Class Schedule (COR)',
                                    'If you upload your Certificate of Registration, your class schedule is stored to help club admins check member availability for events. This is optional.'),
                                _privacySection('Audition Media',
                                    'Photos and videos submitted for club auditions are stored securely and are only visible to the club\'s administrators for evaluation purposes.'),
                                _privacySection('Data Sharing',
                                    'Your data is not sold or shared with third parties. It is only accessible to ARCU Connect administrators and the club admins of clubs you apply to.'),
                                _privacySection('Data Security',
                                    'Your data is stored in Firebase (Google Cloud) with industry-standard security. Passwords are encrypted and never stored in plain text.'),
                                _privacySection('Your Rights',
                                    'You may request deletion of your account and data by contacting the system administrator. You can update your profile information at any time through Settings.'),
                                _privacySection('Contact',
                                    'For privacy concerns, contact the ARCU Connect system administrator at your institution.'),
                              ],
                            ),
                          ),
                          actions: [
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF8B1A1A),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Close'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                );
              },
            ),
    );
  }

  Widget _privacySection(String title, String body) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: Color(0xFF8B1A1A))),
            const SizedBox(height: 4),
            Text(body,
                style: TextStyle(
                    fontSize: 12, color: Colors.grey.shade700, height: 1.5)),
          ],
        ),
      );

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF8B1A1A),
              letterSpacing: 0.5,
            )),
      );

  Widget _settingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
  }) =>
      Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 2))
          ],
        ),
        child: ListTile(
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF8B1A1A).withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: const Color(0xFF8B1A1A), size: 20),
          ),
          title: Text(title,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          subtitle: Text(subtitle,
              style: TextStyle(fontSize: 12, color: Colors.grey[600])),
          trailing: onTap != null
              ? Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey[400])
              : null,
          onTap: onTap,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
}
