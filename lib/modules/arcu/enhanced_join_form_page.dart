import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'services/cv_analysis_service.dart';
import 'services/scheduling_service.dart';
import 'services/talent_analytics_service.dart';
import 'cv_analysis_result_page.dart';

class EnhancedJoinFormPage extends StatefulWidget {
  final String clubName;
  final int clubId;
  final String clubType; // 'fashion', 'dance', 'vocal', 'music'
  
  const EnhancedJoinFormPage({
    super.key,
    required this.clubName,
    required this.clubId,
    required this.clubType,
  });

  @override
  State<EnhancedJoinFormPage> createState() => _EnhancedJoinFormPageState();
}

class _EnhancedJoinFormPageState extends State<EnhancedJoinFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _studentIdController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  
  File? _selectedMedia;
  bool _analyzing = false;
  bool _submitting = false;
  Map<String, dynamic>? _cvAnalysisResult;
  
  int _currentStep = 0;
  
  @override
  void dispose() {
    _fullNameController.dispose();
    _studentIdController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _pickMedia() async {
    final ImagePicker picker = ImagePicker();
    
    if (widget.clubType == 'vocal' || widget.clubType == 'music') {
      // For vocal/music clubs, we'd need audio picker
      // For now, show dialog
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Audio recording feature coming soon!'),
        ),
      );
      return;
    }
    
    // For fashion/dance clubs, pick image or video
    final XFile? media = await picker.pickImage(source: ImageSource.gallery);
    
    if (media != null) {
      setState(() {
        _selectedMedia = File(media.path);
      });
    }
  }

  Future<void> _analyzeMedia() async {
    if (_selectedMedia == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a photo/video first')),
      );
      return;
    }
    
    setState(() => _analyzing = true);
    
    try {
      // Upload media and get URL (implement your upload logic)
      String mediaUrl = 'UPLOADED_MEDIA_URL'; // Replace with actual upload
      
      Map<String, dynamic> result;
      
      if (widget.clubType == 'fashion' || widget.clubType == 'dance') {
        result = await CVAnalysisService.analyzePoseAndBody(
          mediaUrl: mediaUrl,
          clubType: widget.clubType,
        );
      } else {
        result = await CVAnalysisService.analyzeVocalRange(
          audioUrl: mediaUrl,
        );
      }
      
      if (result['success']) {
        setState(() {
          _cvAnalysisResult = result;
          _analyzing = false;
        });
        
        // Get preliminary screening
        final screening = await CVAnalysisService.getPreliminaryScreening(
          clubId: widget.clubId,
          cvAnalysis: result,
        );
        
        if (screening['success']) {
          _showScreeningResult(screening);
        }
      } else {
        setState(() => _analyzing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Analysis failed: ${result['error']}')),
        );
      }
    } catch (e) {
      setState(() => _analyzing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  void _showScreeningResult(Map<String, dynamic> screening) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CVAnalysisResultPage(
          clubName: widget.clubName,
          cvAnalysis: _cvAnalysisResult!,
          screeningResult: screening,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.primary;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('Join ${widget.clubName}'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [Colors.grey.shade900, Colors.grey.shade800]
                : [const Color(0xFFF5F7FA), const Color(0xFFE8ECF1)],
          ),
        ),
        child: Stepper(
          currentStep: _currentStep,
          onStepContinue: () {
            if (_currentStep < 2) {
              setState(() => _currentStep++);
            } else {
              _submitApplication();
            }
          },
          onStepCancel: () {
            if (_currentStep > 0) {
              setState(() => _currentStep--);
            }
          },
          steps: [
            Step(
              title: const Text('Personal Info'),
              content: _buildPersonalInfoStep(isDark),
              isActive: _currentStep >= 0,
            ),
            Step(
              title: const Text('AI Verification'),
              content: _buildAIVerificationStep(isDark, accent),
              isActive: _currentStep >= 1,
            ),
            Step(
              title: const Text('Schedule'),
              content: _buildScheduleStep(isDark),
              isActive: _currentStep >= 2,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalInfoStep(bool isDark) {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          TextFormField(
            controller: _fullNameController,
            decoration: InputDecoration(
              labelText: 'Full Name',
              filled: true,
              fillColor: isDark ? Colors.grey.shade800 : Colors.white,
            ),
            validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _studentIdController,
            decoration: InputDecoration(
              labelText: 'Student ID',
              filled: true,
              fillColor: isDark ? Colors.grey.shade800 : Colors.white,
            ),
            validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _emailController,
            decoration: InputDecoration(
              labelText: 'Email',
              filled: true,
              fillColor: isDark ? Colors.grey.shade800 : Colors.white,
            ),
            validator: (v) => v?.contains('@') ?? false ? null : 'Invalid email',
          ),
        ],
      ),
    );
  }

  Widget _buildAIVerificationStep(bool isDark, Color accent) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: accent.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Icon(Icons.camera_alt, size: 48, color: accent),
              const SizedBox(height: 8),
              Text(
                _getMediaInstructions(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_selectedMedia != null)
          Container(
            height: 200,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              image: DecorationImage(
                image: FileImage(_selectedMedia!),
                fit: BoxFit.cover,
              ),
            ),
          ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _pickMedia,
          icon: const Icon(Icons.upload),
          label: Text(_selectedMedia == null ? 'Upload Media' : 'Change Media'),
        ),
        if (_selectedMedia != null) ...[
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _analyzing ? null : _analyzeMedia,
            icon: _analyzing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.analytics),
            label: Text(_analyzing ? 'Analyzing...' : 'Analyze with AI'),
            style: ElevatedButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: Colors.white,
            ),
          ),
        ],
        if (_cvAnalysisResult != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green),
            ),
            child: Column(
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 48),
                const SizedBox(height: 8),
                const Text(
                  'Analysis Complete!',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Text(_getAnalysisPreview()),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildScheduleStep(bool isDark) {
    return Column(
      children: [
        const Text(
          'Our AI will generate a conflict-free schedule for you based on your class schedule.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: () {
            // Navigate to schedule selection
          },
          icon: const Icon(Icons.calendar_today),
          label: const Text('Select Preferred Days'),
        ),
      ],
    );
  }

  String _getMediaInstructions() {
    switch (widget.clubType) {
      case 'fashion':
        return 'Upload a full-body photo for height and posture analysis';
      case 'dance':
        return 'Upload a video of your dance performance for sync analysis';
      case 'vocal':
      case 'music':
        return 'Record or upload an audio clip for vocal range analysis';
      default:
        return 'Upload your performance media';
    }
  }

  String _getAnalysisPreview() {
    if (_cvAnalysisResult == null) return '';
    
    if (widget.clubType == 'fashion' || widget.clubType == 'dance') {
      return 'Height: ${_cvAnalysisResult!['height_cm']}cm\n'
          'Weight: ${_cvAnalysisResult!['weight_kg']}kg\n'
          'Confidence: ${(_cvAnalysisResult!['confidence'] * 100).toStringAsFixed(1)}%';
    } else {
      return 'Vocal Range: ${_cvAnalysisResult!['vocal_range']}\n'
          'Pitch Accuracy: ${(_cvAnalysisResult!['pitch_accuracy'] * 100).toStringAsFixed(1)}%';
    }
  }

  Future<void> _submitApplication() async {
    if (!_formKey.currentState!.validate()) return;
    if (_cvAnalysisResult == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete AI verification first')),
      );
      return;
    }
    
    setState(() => _submitting = true);
    
    // Submit application with CV analysis results
    // Implement your submission logic here
    
    setState(() => _submitting = false);
  }
}
