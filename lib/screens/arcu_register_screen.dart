import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'arcu_login_screen.dart';
import '../modules/arcu/services/cor_schedule_service.dart';
import '../modules/arcu/services/cor_ocr_service.dart';

class ARCURegisterScreen extends StatefulWidget {
  const ARCURegisterScreen({super.key});

  @override
  State<ARCURegisterScreen> createState() => _ARCURegisterScreenState();
}

class _ARCURegisterScreenState extends State<ARCURegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _ageController = TextEditingController();
  final _gradeSectionController = TextEditingController();
  final _studentNumberController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  XFile? _profileImage;
  Uint8List? _profileImageBytes;
  final _picker = ImagePicker();
  String? _scannedQrCode; // stores the raw QR value from the school ID
  Uint8List? _corImageBytes; // COR image for schedule extraction
  List<ClassSlot> _parsedSchedule = [];
  bool _parsingCOR = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _fullNameController.dispose();
    _ageController.dispose();
    _gradeSectionController.dispose();
    _studentNumberController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<Uint8List> _compressImage(Uint8List raw) async {
    final codec = await ui.instantiateImageCodec(raw, targetWidth: 200, targetHeight: 200);
    final frame = await codec.getNextFrame();
    final byteData = await frame.image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      final raw = await picked.readAsBytes();
      final compressed = await _compressImage(raw);
      setState(() {
        _profileImage = picked;
        _profileImageBytes = compressed;
      });
    }
  }

  Future<void> _scanQrCode() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const _RegistrationQRScannerPage()),
    );
    if (result != null && mounted) {
      setState(() => _scannedQrCode = result);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('QR code scanned successfully! ✅'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _pickCOR() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    final bytes = await picked.readAsBytes();
    setState(() {
      _corImageBytes = bytes;
      _parsedSchedule = [];
      _parsingCOR = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Reading your COR with on-device OCR... ⏳'),
        duration: Duration(seconds: 20),
      ),
    );

    final (slots, errorMsg) = await CORScheduleOCRService.parseCORWithOCR(bytes);

    if (!mounted) return;
    setState(() {
      _parsedSchedule = slots;
      _parsingCOR = false;
    });

    ScaffoldMessenger.of(context).clearSnackBars();
    if (slots.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Found ${slots.length} class slots ✅'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      // Show error dialog with manual entry option
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Could Not Read COR'),
          content: Text(
            errorMsg ?? 'The AI could not extract your schedule.\n\nTry a clearer, well-lit photo — or enter your schedule manually.',
            style: const TextStyle(fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Try Again'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _showManualEntry();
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

  Future<void> _showManualEntry() async {
    final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
    final List<ClassSlot> tempSlots = List.from(_parsedSchedule);

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final codeCtrl = TextEditingController();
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
                    if (tempSlots.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Added (${tempSlots.length}):',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                            ...tempSlots.map((s) => Text(
                                  '${s.day} · ${s.timeLabel} · ${s.subjectCode}',
                                  style: const TextStyle(fontSize: 11),
                                )),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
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
                    DropdownButtonFormField<String>(
                      value: selectedDay,
                      decoration: const InputDecoration(
                          labelText: 'Day', border: OutlineInputBorder(), isDense: true),
                      items: days.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                      onChanged: (v) => setDialogState(() => selectedDay = v ?? 'Monday'),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              final t = await showTimePicker(context: ctx, initialTime: startTime);
                              if (t != null) setDialogState(() => startTime = t);
                            },
                            child: Text('Start: ${startTime.format(ctx)}', style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              final t = await showTimePicker(context: ctx, initialTime: endTime);
                              if (t != null) setDialogState(() => endTime = t);
                            },
                            child: Text('End: ${endTime.format(ctx)}', style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          if (codeCtrl.text.trim().isEmpty) return;
                          setDialogState(() {
                            tempSlots.add(ClassSlot(
                              subjectCode: codeCtrl.text.trim().toUpperCase(),
                              subjectTitle: '',
                              day: selectedDay,
                              startMinutes: startTime.hour * 60 + startTime.minute,
                              endMinutes: endTime.hour * 60 + endTime.minute,
                            ));
                          });
                          codeCtrl.clear();
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Add Slot'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: tempSlots.isEmpty ? null : () {
                  setState(() => _parsedSchedule = List.from(tempSlots));
                  Navigator.pop(ctx);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8B1A1A),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Done'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      // Create user with Firebase Auth
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (credential.user != null) {
        // Upload profile picture if selected
        String profilePicUrl = '';
        if (_profileImageBytes != null) {
          // Store as base64 in Firestore (Firebase Storage requires Blaze plan)
          profilePicUrl = 'data:image/png;base64,${base64Encode(_profileImageBytes!)}';
        }

        // Save user profile data to Firestore
        await FirebaseFirestore.instance
            .collection('users')
            .doc(credential.user!.uid)
            .set({
          'email': _emailController.text.trim(),
          'fullName': _fullNameController.text.trim(),
          'age': int.tryParse(_ageController.text) ?? 0,
          'gradeSection': _gradeSectionController.text.trim(),
          'studentNumber': _studentNumberController.text.trim(),
          'phone': _phoneController.text.trim(),
          'address': _addressController.text.trim(),
          'role': 'student',
          'profilePicUrl': profilePicUrl,
          'qrCode': _scannedQrCode ?? '',   // school ID QR value for quick login
          'classSchedule': _parsedSchedule.map((s) => s.toMap()).toList(),
          'scheduleUpdatedAt': _parsedSchedule.isNotEmpty ? FieldValue.serverTimestamp() : null,
          'createdAt': FieldValue.serverTimestamp(),
        });

        if (mounted) {
          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Registration successful! Please login.'),
              backgroundColor: Colors.green,
            ),
          );

          // Navigate back to login
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const ARCULoginScreen()),
          );
        }
      }
    } on FirebaseAuthException catch (e) {
      String message = 'Registration failed';
      if (e.code == 'weak-password') {
        message = 'Password is too weak (minimum 6 characters)';
      } else if (e.code == 'email-already-in-use') {
        message = 'Email already registered';
      } else if (e.code == 'invalid-email') {
        message = 'Invalid email format';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF8B1A1A),
              const Color(0xFFC0392B),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Text(
                      'Create Account',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              // Form
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(30),
                      topRight: Radius.circular(30),
                    ),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Personal Information',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF8B1A1A),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Profile Picture
                          Center(
                            child: GestureDetector(
                              onTap: _pickImage,
                              child: Stack(
                                children: [
                                  CircleAvatar(
                                    radius: 52,
                                    backgroundColor: const Color(0xFF8B1A1A).withOpacity(0.1),
                                    backgroundImage: _profileImageBytes != null
                                        ? MemoryImage(_profileImageBytes!) as ImageProvider
                                        : null,
                                    child: _profileImageBytes == null
                                        ? const Icon(Icons.person,
                                            size: 52, color: Color(0xFF8B1A1A))
                                        : null,
                                  ),
                                  Positioned(
                                    bottom: 0,
                                    right: 0,
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF8B1A1A),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.camera_alt,
                                          color: Colors.white, size: 16),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Center(
                            child: Text(
                              'Tap to add profile picture',
                              style: TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Full Name
                          _buildTextField(
                            controller: _fullNameController,
                            label: 'Full Name',
                            icon: Icons.person,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your full name';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Age and Grade/Section in a row
                          Row(
                            children: [
                              Expanded(
                                child: _buildTextField(
                                  controller: _ageController,
                                  label: 'Age',
                                  icon: Icons.cake,
                                  keyboardType: TextInputType.number,
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Required';
                                    }
                                    if (int.tryParse(value) == null) {
                                      return 'Invalid';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
                                child: _buildTextField(
                                  controller: _gradeSectionController,
                                  label: 'Grade/Section',
                                  icon: Icons.school,
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Required';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Student Number
                          _buildTextField(
                            controller: _studentNumberController,
                            label: 'Student Number',
                            icon: Icons.badge,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your student number';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // School ID QR Code
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: _scannedQrCode != null
                                    ? Colors.green
                                    : const Color(0xFF8B1A1A).withOpacity(0.3),
                                width: 1.5,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              color: _scannedQrCode != null
                                  ? Colors.green.withOpacity(0.05)
                                  : const Color(0xFF8B1A1A).withOpacity(0.03),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      _scannedQrCode != null
                                          ? Icons.check_circle
                                          : Icons.qr_code,
                                      color: _scannedQrCode != null
                                          ? Colors.green
                                          : const Color(0xFF8B1A1A),
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'School ID QR Code',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: _scannedQrCode != null
                                            ? Colors.green
                                            : const Color(0xFF8B1A1A),
                                      ),
                                    ),
                                    const Spacer(),
                                    if (_scannedQrCode != null)
                                      TextButton(
                                        onPressed: _scanQrCode,
                                        child: const Text('Re-scan',
                                            style: TextStyle(fontSize: 12)),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _scannedQrCode != null
                                      ? 'QR linked ✅ — you can use your ID to log in quickly'
                                      : 'Scan the QR code on your school ID to enable quick login',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                if (_scannedQrCode == null) ...[
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      onPressed: _scanQrCode,
                                      icon: const Icon(Icons.qr_code_scanner),
                                      label: const Text('Scan School ID QR'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: const Color(0xFF8B1A1A),
                                        side: const BorderSide(
                                            color: Color(0xFF8B1A1A)),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Center(
                                    child: Text(
                                      'Optional — you can skip this and scan later',
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey.shade400),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // ── COR Upload for Schedule ──────────────────
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: _parsedSchedule.isNotEmpty
                                    ? Colors.green
                                    : _corImageBytes != null
                                        ? Colors.orange
                                        : const Color(0xFF8B1A1A).withOpacity(0.3),
                                width: 1.5,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              color: _parsedSchedule.isNotEmpty
                                  ? Colors.green.withOpacity(0.05)
                                  : const Color(0xFF8B1A1A).withOpacity(0.03),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      _parsedSchedule.isNotEmpty
                                          ? Icons.check_circle
                                          : Icons.calendar_month,
                                      color: _parsedSchedule.isNotEmpty
                                          ? Colors.green
                                          : const Color(0xFF8B1A1A),
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Class Schedule (COR)',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: _parsedSchedule.isNotEmpty
                                            ? Colors.green
                                            : const Color(0xFF8B1A1A),
                                      ),
                                    ),
                                    const Spacer(),
                                    if (_corImageBytes != null)
                                      TextButton(
                                        onPressed: _parsingCOR ? null : _pickCOR,
                                        child: const Text('Re-upload',
                                            style: TextStyle(fontSize: 12)),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _parsedSchedule.isNotEmpty
                                      ? '${_parsedSchedule.length} class slots extracted ✅'
                                      : _parsingCOR
                                          ? 'Reading your COR with AI...'
                                          : 'Upload a photo of your COR so the app knows when you have class',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                // Show parsed schedule preview
                                if (_parsedSchedule.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade50,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: _parsedSchedule.take(4).map((slot) {
                                        return Padding(
                                          padding: const EdgeInsets.only(bottom: 4),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 6,
                                                height: 6,
                                                decoration: const BoxDecoration(
                                                  color: Color(0xFF8B1A1A),
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  '${slot.day} · ${slot.timeLabel} · ${slot.subjectCode}',
                                                  style: const TextStyle(fontSize: 11),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }).toList()
                                        ..addAll(_parsedSchedule.length > 4
                                            ? [
                                                Padding(
                                                  padding: const EdgeInsets.only(top: 2),
                                                  child: Text(
                                                    '+ ${_parsedSchedule.length - 4} more...',
                                                    style: TextStyle(
                                                        fontSize: 11,
                                                        color: Colors.grey.shade500),
                                                  ),
                                                )
                                              ]
                                            : []),
                                    ),
                                  ),
                                ],
                                if (_parsingCOR)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 12),
                                    child: Center(
                                      child: SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Color(0xFF8B1A1A),
                                        ),
                                      ),
                                    ),
                                  ),
                                if (!_parsingCOR && _parsedSchedule.isEmpty) ...[
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      onPressed: _pickCOR,
                                      icon: const Icon(Icons.upload_file),
                                      label: const Text('Upload COR Photo'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: const Color(0xFF8B1A1A),
                                        side: const BorderSide(
                                            color: Color(0xFF8B1A1A)),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Center(
                                    child: Text(
                                      'Optional — enables availability checking for club events',
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey.shade400),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),

                          // Phone Number
                          _buildTextField(
                            controller: _phoneController,
                            label: 'Phone Number',
                            icon: Icons.phone,
                            keyboardType: TextInputType.phone,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your phone number';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Address
                          _buildTextField(
                            controller: _addressController,
                            label: 'Address',
                            icon: Icons.home,
                            maxLines: 2,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your address';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 24),

                          const Text(
                            'Account Credentials',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF8B1A1A),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Email
                          _buildTextField(
                            controller: _emailController,
                            label: 'Email',
                            icon: Icons.email,
                            keyboardType: TextInputType.emailAddress,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your email';
                              }
                              if (!value.contains('@')) {
                                return 'Please enter a valid email';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Password
                          _buildTextField(
                            controller: _passwordController,
                            label: 'Password',
                            icon: Icons.lock,
                            obscureText: _obscurePassword,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter a password';
                              }
                              if (value.length < 6) {
                                return 'Password must be at least 6 characters';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Confirm Password
                          _buildTextField(
                            controller: _confirmPasswordController,
                            label: 'Confirm Password',
                            icon: Icons.lock_outline,
                            obscureText: _obscureConfirmPassword,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirmPassword
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscureConfirmPassword = !_obscureConfirmPassword;
                                });
                              },
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please confirm your password';
                              }
                              if (value != _passwordController.text) {
                                return 'Passwords do not match';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 32),

                          // Register Button
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _register,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF8B1A1A),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation(Colors.white),
                                      ),
                                    )
                                  : const Text(
                                      'REGISTER',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Already have account
                          Center(
                            child: TextButton(
                              onPressed: () {
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                    builder: (_) => const ARCULoginScreen(),
                                  ),
                                );
                              },
                              child: const Text(
                                'Already have an account? Login',
                                style: TextStyle(
                                  color: Color(0xFF8B1A1A),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffixIcon,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFF8B1A1A)),
        suffixIcon: suffixIcon,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF8B1A1A), width: 2),
        ),
      ),
      keyboardType: keyboardType,
      obscureText: obscureText,
      maxLines: maxLines,
      validator: validator,
    );
  }
}

// ── QR Scanner for Registration ──────────────────────────────────────────────
class _RegistrationQRScannerPage extends StatefulWidget {
  const _RegistrationQRScannerPage();

  @override
  State<_RegistrationQRScannerPage> createState() =>
      _RegistrationQRScannerPageState();
}

class _RegistrationQRScannerPageState
    extends State<_RegistrationQRScannerPage> {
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
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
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
            bottom: 60,
            left: 0,
            right: 0,
            child: Column(
              children: [
                const Icon(Icons.qr_code_scanner, color: Colors.white, size: 32),
                const SizedBox(height: 12),
                Text(
                  'Point the camera at the QR code\non your school ID',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
