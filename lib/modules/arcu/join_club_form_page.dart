import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

import 'application_submitted_page.dart';
import 'services/gemini_service.dart';
import 'services/cloudinary_service.dart';

// ─── Club-type detection ──────────────────────────────────────────────────────

enum _AuditionType { photo, video, none }

class _ClubAuditionConfig {
  final _AuditionType type;
  final String instruction;
  final String mediaLabel;

  const _ClubAuditionConfig({
    required this.type,
    required this.instruction,
    required this.mediaLabel,
  });
}

_ClubAuditionConfig _getAuditionConfig(String clubName) {
  final lower = clubName.toLowerCase().trim();

  if (lower.contains('lgdc') || lower.contains('league of great dance')) {
    return const _ClubAuditionConfig(
      type: _AuditionType.video,
      instruction: 'Record a short dance video (max 2 min)',
      mediaLabel: 'Dance Video Link (Google Drive / YouTube)',
    );
  }
  if (lower.contains('fashion icon') || lower.contains('fashion')) {
    return const _ClubAuditionConfig(
      type: _AuditionType.photo,
      instruction: 'Take a full-body photo showing your outfit and face',
      mediaLabel: 'Audition Photo',
    );
  }
  if (lower.contains('g-clef') || lower.contains('gclef') || lower.contains('g clef')) {
    return const _ClubAuditionConfig(
      type: _AuditionType.video,
      instruction: 'Record yourself playing an instrument or singing (max 2 min)',
      mediaLabel: 'Performance Video Link (Google Drive / YouTube)',
    );
  }
  if (lower.contains('himig malaya') || lower.contains('himig')) {
    return const _ClubAuditionConfig(
      type: _AuditionType.video,
      instruction: 'Record yourself singing (max 2 min)',
      mediaLabel: 'Singing Video Link (Google Drive / YouTube)',
    );
  }

  return const _ClubAuditionConfig(
    type: _AuditionType.none,
    instruction: '',
    mediaLabel: '',
  );
}

// ─── Page ─────────────────────────────────────────────────────────────────────

class JoinClubFormPage extends StatefulWidget {
  final String clubName;
  final int clubId;
  const JoinClubFormPage({super.key, required this.clubName, required this.clubId});

  @override
  State<JoinClubFormPage> createState() => _JoinClubFormPageState();
}

class _JoinClubFormPageState extends State<JoinClubFormPage>
    with TickerProviderStateMixin {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _skillsController = TextEditingController();
  final TextEditingController _videoUrlController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ImagePicker _picker = ImagePicker();

  bool _submitting = false;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  Map<String, dynamic>? _userData;
  bool _loadingUser = true;

  // Audition media state
  XFile? _capturedPhoto;
  String? _photoBase64;

  // Video state (Cloudinary)
  XFile? _pickedVideo;
  bool _uploadingMedia = false;
  double _uploadProgress = 0;
  String? _uploadedMediaUrl; // Cloudinary URL after upload

  late _ClubAuditionConfig _auditionConfig;

  @override
  void initState() {
    super.initState();
    _auditionConfig = _getAuditionConfig(widget.clubName);
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _fadeController.forward();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = _auth.currentUser;
    if (user != null) {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      setState(() { _userData = doc.data(); _loadingUser = false; });
    } else {
      setState(() => _loadingUser = false);
    }
  }

  @override
  void dispose() {
    _skillsController.dispose();
    _videoUrlController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _capturePhoto() async {
    try {
      // Show choice: camera or gallery
      final source = await showModalBottomSheet<ImageSource>(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(width: 40, height: 4,
                  decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 16),
              const Text('Choose photo source', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Color(0xFF8B1538)),
                title: const Text('Take a new photo'),
                subtitle: const Text('Opens camera directly'),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Color(0xFF8B1538)),
                title: const Text('Choose from gallery'),
                subtitle: const Text('Pick an existing photo'),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );

      if (source == null) return;

      final XFile? photo = await _picker.pickImage(
        source: source,
        imageQuality: 60,
        maxWidth: 1080,
        maxHeight: 1920,
      );
      if (photo == null) return;
      final bytes = await photo.readAsBytes();
      setState(() {
        _capturedPhoto = photo;
        _photoBase64 = base64Encode(bytes);
        _uploadingMedia = true;
        _uploadProgress = 0;
      });

      // Upload to Cloudinary for admin viewing
      final result = await CloudinaryService.uploadImage(
        File(photo.path),
        onProgress: (p) => setState(() => _uploadProgress = p),
      );

      if (!mounted) return;
      setState(() => _uploadingMedia = false);

      if (result.success) {
        setState(() => _uploadedMediaUrl = result.url);
      }
      // Even if Cloudinary upload fails, we keep the base64 as fallback
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  bool get _auditionMediaProvided {
    switch (_auditionConfig.type) {
      case _AuditionType.photo:  return _photoBase64 != null || _uploadedMediaUrl != null;
      case _AuditionType.video:  return _uploadedMediaUrl != null;
      case _AuditionType.none:   return true;
    }
  }

  Future<void> _pickVideo() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(width: 40, height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            const Text('Choose video source', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.videocam, color: Color(0xFF8B1538)),
              title: const Text('Record a new video'),
              subtitle: const Text('Opens camera'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.video_library, color: Color(0xFF8B1538)),
              title: const Text('Choose from gallery'),
              subtitle: const Text('Pick an existing video'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (source == null || !mounted) return;

    final XFile? video = await _picker.pickVideo(
      source: source,
      maxDuration: const Duration(minutes: 3),
    );
    if (video == null || !mounted) return;

    setState(() {
      _pickedVideo = video;
      _uploadedMediaUrl = null;
      _uploadingMedia = true;
      _uploadProgress = 0;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Uploading video... ⏳'), duration: Duration(seconds: 60)),
    );

    final result = await CloudinaryService.uploadVideo(
      File(video.path),
      onProgress: (p) => setState(() => _uploadProgress = p),
    );

    if (!mounted) return;
    setState(() => _uploadingMedia = false);
    ScaffoldMessenger.of(context).clearSnackBars();

    if (result.success) {
      setState(() => _uploadedMediaUrl = result.url);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Video uploaded ✅'), backgroundColor: Colors.green),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: ${result.error}'), backgroundColor: Colors.red),
      );
    }
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_auditionMediaProvided) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_auditionConfig.type == _AuditionType.photo
            ? 'Please take your audition photo before submitting.'
            : 'Please provide your audition video link before submitting.'),
        backgroundColor: Colors.red,
      ));
      return;
    }

    final user = _auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please log in to submit an application'),
        backgroundColor: Colors.red,
      ));
      return;
    }

    setState(() => _submitting = true);

    try {
      final existingApp = await _firestore
          .collection('applications')
          .where('userId', isEqualTo: user.uid)
          .where('clubName', isEqualTo: widget.clubName)
          .get();

      if (existingApp.docs.isNotEmpty) {
        if (!mounted) return;
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('You have already applied to this club'),
          backgroundColor: Colors.orange,
        ));
        return;
      }

      Map<String, dynamic>? aiResult;
      try {
        aiResult = await GeminiService.analyzeApplication(
          clubName: widget.clubName,
          clubDescription: '',
          applicantName: _userData?['fullName'] ?? 'Applicant',
          skills: _skillsController.text.trim(),
          whyJoin: _videoUrlController.text.trim(),
        );
      } catch (_) {}

      final Map<String, dynamic> auditionFields = {};
      if (_auditionConfig.type == _AuditionType.photo) {
        // Prefer Cloudinary URL; fall back to base64 if upload failed
        if (_uploadedMediaUrl != null) {
          auditionFields['auditionMediaUrl'] = _uploadedMediaUrl;
        } else {
          auditionFields['auditionMediaBase64'] = _photoBase64;
        }
        auditionFields['auditionMediaType'] = 'photo';
        auditionFields['auditionStage'] = 'round1';
      } else if (_auditionConfig.type == _AuditionType.video) {
        auditionFields['auditionVideoUrl'] = _uploadedMediaUrl;
        auditionFields['auditionMediaType'] = 'video';
        auditionFields['auditionStage'] = 'round1';
      }

      await _firestore.collection('applications').add({
        'userId': user.uid,
        'clubName': widget.clubName,
        'clubId': widget.clubId,
        'fullName': _userData?['fullName'] ?? 'Unknown',
        'email': _userData?['email'] ?? user.email,
        'studentNumber': _userData?['studentNumber'] ?? 'N/A',
        'phone': _userData?['phone'] ?? 'N/A',
        'skills': _skillsController.text.trim(),
        'videoUrl': _auditionConfig.type == _AuditionType.video
            ? _videoUrlController.text.trim()
            : null,
        'status': 'pending',
        'aiScore': aiResult?['score'],
        'aiRecommendation': aiResult?['recommendation'],
        'aiStrengths': aiResult?['strengths'],
        'aiWeaknesses': aiResult?['weaknesses'],
        'aiFeedback': aiResult?['feedback'],
        'aiPowered': aiResult?['aiPowered'] ?? false,
        'createdAt': FieldValue.serverTimestamp(),
        ...auditionFields,
      });

      if (!mounted) return;
      setState(() => _submitting = false);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => ApplicationSubmittedPage(clubName: widget.clubName)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color accent = const Color(0xFF8B1538);
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    if (_loadingUser) {
      return Scaffold(body: Center(child: CircularProgressIndicator(color: accent)));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Join ${widget.clubName}'),
        backgroundColor: accent,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [Colors.grey.shade900, Colors.grey.shade800, Colors.grey.shade900]
                : [const Color(0xFFF5F7FA), const Color(0xFFE8ECF1), const Color(0xFFF5F7FA)],
          ),
        ),
        child: SingleChildScrollView(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // User info
                    _card(isDark: isDark, child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Your Information', style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : Colors.grey.shade900,
                        )),
                        const SizedBox(height: 16),
                        _infoRow('Name', _userData?['fullName'] ?? 'N/A', isDark),
                        _infoRow('Student Number', _userData?['studentNumber'] ?? 'N/A', isDark),
                        _infoRow('Email', _userData?['email'] ?? 'N/A', isDark),
                      ],
                    )),
                    const SizedBox(height: 24),

                    // Skills
                    _field(
                      controller: _skillsController,
                      label: 'Your skills / talents',
                      hint: 'e.g., Guitar, Vocals, Photography, Dancing',
                      validator: (v) => (v == null || v.isEmpty) ? 'Please describe your skills' : null,
                      isDark: isDark,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 20),

                    // Audition section
                    if (_auditionConfig.type != _AuditionType.none) ...[
                      _buildAuditionSection(accent, isDark),
                      const SizedBox(height: 20),
                    ] else ...[
                      _buildGenericVideoSection(accent, isDark),
                      const SizedBox(height: 20),
                    ],

                    // Submit
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _submitting ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          backgroundColor: accent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 8,
                          shadowColor: accent.withOpacity(0.4),
                        ),
                        child: _submitting
                            ? const SizedBox(width: 20, height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white)))
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.send, size: 20),
                                  SizedBox(width: 8),
                                  Text('Submit Application',
                                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAuditionSection(Color accent, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Warning banner
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFFFEBEE),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.red.shade300),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('⚠️', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _auditionConfig.type == _AuditionType.photo
                      ? 'Important: Submit an honest, unfiltered photo. '
                        'Heavily edited or filtered photos will be disqualified during the F2F audition.'
                      : 'Important: Submit an honest, unfiltered video. '
                        'Heavily edited or filtered videos will be disqualified during the F2F audition.',
                  style: TextStyle(color: Colors.red.shade800, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        _card(isDark: isDark, accentBorder: accent, child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _auditionConfig.type == _AuditionType.photo ? Icons.camera_alt : Icons.videocam,
                  color: accent, size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text('Audition Requirement', style: TextStyle(
                fontWeight: FontWeight.w600, fontSize: 15,
                color: isDark ? Colors.white : Colors.grey.shade900,
              ))),
            ]),
            const SizedBox(height: 12),
            Text(_auditionConfig.instruction, style: TextStyle(
              fontSize: 14, color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
            )),
            const SizedBox(height: 16),

            // Photo capture
            if (_auditionConfig.type == _AuditionType.photo) ...[
              if (_capturedPhoto != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(File(_capturedPhoto!.path),
                      height: 220, width: double.infinity, fit: BoxFit.cover),
                ),
                const SizedBox(height: 8),
                if (_uploadingMedia)
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Uploading photo... ${(_uploadProgress * 100).toStringAsFixed(0)}%',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: _uploadProgress > 0 ? _uploadProgress : null,
                      backgroundColor: Colors.grey.shade200,
                      color: accent,
                      borderRadius: BorderRadius.circular(4),
                      minHeight: 5,
                    ),
                    const SizedBox(height: 8),
                  ])
                else if (_uploadedMediaUrl != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(children: [
                      const Icon(Icons.cloud_done, color: Colors.green, size: 16),
                      const SizedBox(width: 6),
                      Text('Photo uploaded ✅', style: TextStyle(
                        color: Colors.green.shade700, fontSize: 12, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                const SizedBox(height: 4),
              ],
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _uploadingMedia ? null : _capturePhoto,
                  icon: const Icon(Icons.add_a_photo),
                  label: Text(_capturedPhoto == null ? 'Add Audition Photo' : 'Change Photo'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent, foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],

            // Video upload (Cloudinary)
            if (_auditionConfig.type == _AuditionType.video) ...[
              // Uploaded state
              if (_uploadedMediaUrl != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.green.shade300),
                  ),
                  child: Row(children: [
                    const Icon(Icons.check_circle, color: Colors.green, size: 20),
                    const SizedBox(width: 10),
                    Expanded(child: Text('Video uploaded ✅',
                        style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.w600))),
                    TextButton(
                      onPressed: _uploadingMedia ? null : _pickVideo,
                      child: const Text('Change', style: TextStyle(fontSize: 12)),
                    ),
                  ]),
                ),
                const SizedBox(height: 8),
              ],

              // Upload progress
              if (_uploadingMedia) ...[
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Uploading... ${(_uploadProgress * 100).toStringAsFixed(0)}%',
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: _uploadProgress > 0 ? _uploadProgress : null,
                    backgroundColor: Colors.grey.shade200,
                    color: accent,
                    borderRadius: BorderRadius.circular(4),
                    minHeight: 6,
                  ),
                ]),
                const SizedBox(height: 12),
              ],

              // Pick video button
              if (_uploadedMediaUrl == null && !_uploadingMedia)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _pickVideo,
                    icon: const Icon(Icons.video_call),
                    label: const Text('Record or Upload Video'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent, foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
            ],
          ],
        )),
      ],
    );
  }

  Widget _buildGenericVideoSection(Color accent, bool isDark) {
    return _card(isDark: isDark, accentBorder: accent, child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: accent.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
            child: Icon(Icons.videocam, color: accent, size: 20),
          ),
          const SizedBox(width: 12),
          Text('Audition Video (optional)', style: TextStyle(
            fontWeight: FontWeight.w500, fontSize: 15,
            color: isDark ? Colors.white : Colors.grey.shade900,
          )),
        ]),
        const SizedBox(height: 16),
        _field(controller: _videoUrlController, label: 'Video URL',
            hint: 'Paste your video link here', isDark: isDark, isVideoField: true),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isDark ? Colors.grey.shade700.withOpacity(0.3) : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('How to get your video link:', style: TextStyle(
              fontWeight: FontWeight.w600, fontSize: 12,
              color: isDark ? Colors.white : Colors.grey.shade800,
            )),
            const SizedBox(height: 8),
            Text('• Google Drive: Upload video → Right-click → "Share" → "Anyone with link" → Copy link',
                style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600, fontSize: 11)),
            const SizedBox(height: 4),
            Text('• YouTube: Upload as "Unlisted" → Copy video URL',
                style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600, fontSize: 11)),
          ]),
        ),
      ],
    ));
  }

  Widget _card({required bool isDark, required Widget child, Color? accentBorder}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade800.withOpacity(0.6) : Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(20),
        border: accentBorder != null ? Border.all(color: accentBorder.withOpacity(0.2)) : null,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 25, offset: const Offset(0, 10), spreadRadius: -5)],
      ),
      child: child,
    );
  }

  Widget _infoRow(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 120, child: Text(label, style: TextStyle(
          color: isDark ? Colors.grey.shade400 : Colors.grey.shade600, fontSize: 14))),
        Expanded(child: Text(value, style: TextStyle(
          color: isDark ? Colors.white : Colors.grey.shade900, fontSize: 14, fontWeight: FontWeight.w500))),
      ]),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    String? hint,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    required bool isDark,
    bool isVideoField = false,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      maxLines: maxLines,
      style: TextStyle(color: isDark ? Colors.white : Colors.grey.shade900),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600),
        hintStyle: TextStyle(color: isDark ? Colors.grey.shade500 : Colors.grey.shade400),
        filled: true,
        fillColor: isDark ? Colors.grey.shade800.withOpacity(0.4) : Colors.white.withOpacity(0.7),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.grey.withOpacity(0.2))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.grey.withOpacity(0.2))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      ),
    );
  }
}
