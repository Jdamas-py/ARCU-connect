import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/ai_scoring_service.dart';
import 'package:url_launcher/url_launcher.dart';

class ScoreApplicationPage extends StatefulWidget {
  final String applicationId;
  final Map<String, dynamic> applicationData;

  const ScoreApplicationPage({
    super.key,
    required this.applicationId,
    required this.applicationData,
  });

  @override
  State<ScoreApplicationPage> createState() => _ScoreApplicationPageState();
}

class _ScoreApplicationPageState extends State<ScoreApplicationPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  Map<String, double> _scores = {};
  bool _isLoading = false;
  double _totalScore = 0.0;
  String _recommendation = '';
  Map<String, dynamic>? _aiAnalysis;
  final _feedbackController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initializeScores();
  }

  void _initializeScores() {
    final clubType = widget.applicationData['clubName'] ?? '';
    final criteria = AIScoringService.getCriteriaForClub(clubType);
    
    for (var criterion in criteria) {
      _scores[criterion['key']] = 0.0;
    }
    
    // Load existing scores if any
    if (widget.applicationData['scores'] != null) {
      final existingScores = widget.applicationData['scores'] as Map<String, dynamic>;
      existingScores.forEach((key, value) {
        if (key != 'totalScore' && key != 'scoredBy' && key != 'scoredAt') {
          _scores[key] = (value as num).toDouble();
        }
      });
      _calculateScore();
    }
    // Load existing feedback
    _feedbackController.text = widget.applicationData['adminFeedback'] ?? '';
  }

  void _calculateScore() {
    final clubType = widget.applicationData['clubName'] ?? '';
    _totalScore = AIScoringService.calculateTotalScore(_scores, clubType);
    _recommendation = AIScoringService.getRecommendation(_totalScore);
    
    // Get AI analysis
    _aiAnalysis = AIScoringService.analyzePerformance(_scores, clubType);
    
    setState(() {});
  }

  Future<void> _saveScores() async {
    if (!AIScoringService.validateScores(_scores)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid scores. Each score must be between 0 and 25.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = _auth.currentUser;
      final clubType = widget.applicationData['clubName'] ?? '';
      
      // Get other scores for comparison
      final otherApps = await _firestore
          .collection('applications')
          .where('clubName', isEqualTo: clubType)
          .where('scores.totalScore', isGreaterThan: 0)
          .get();
      
      final otherScores = otherApps.docs
          .where((doc) => doc.id != widget.applicationId)
          .map((doc) => (doc.data()['scores']['totalScore'] as num).toDouble())
          .toList();

      // Generate full report
      final report = AIScoringService.generateReport(_scores, clubType, otherScores);

      // Save to Firebase
      await _firestore.collection('applications').doc(widget.applicationId).update({
        'scores': {
          ..._scores,
          'totalScore': _totalScore,
          'scoredBy': user?.uid,
          'scoredAt': FieldValue.serverTimestamp(),
        },
        'aiAnalysis': {
          'recommendation': report['recommendation'],
          'confidence': report['confidence'],
          'strengths': report['strengths'],
          'weaknesses': report['weaknesses'],
          'suggestions': report['suggestions'],
          'percentile': report['percentile'],
          'rank': report['rank'],
          'total': report['total'],
        },
        'adminFeedback': _feedbackController.text.trim(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Scores saved successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving scores: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _openVideo() async {
    final videoUrl = widget.applicationData['videoUrl'];
    if (videoUrl != null && videoUrl.toString().isNotEmpty) {
      final uri = Uri.parse(videoUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final clubType = widget.applicationData['clubName'] ?? '';
    final criteria = AIScoringService.getCriteriaForClub(clubType);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Score Application'),
        backgroundColor: const Color(0xFF8B1538),
        foregroundColor: Colors.white,
        actions: [
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(Colors.white),
                  ),
                ),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _saveScores,
              tooltip: 'Save Scores',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Applicant Info Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.applicationData['fullName'] ?? 'Unknown',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('Club: ${widget.applicationData['clubName']}'),
                    Text('Student #: ${widget.applicationData['studentNumber']}'),
                    Text('Email: ${widget.applicationData['email']}'),
                    const SizedBox(height: 12),
                    if (widget.applicationData['skills'] != null) ...[
                      const Text(
                        'Skills/Talents:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(widget.applicationData['skills']),
                    ],
                    if (widget.applicationData['videoUrl'] != null) ...[
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: _openVideo,
                        icon: const Icon(Icons.play_circle),
                        label: const Text('Watch Audition Video'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF8B1538),
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Scoring Section
            const Text(
              'Evaluation Criteria',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            ...criteria.map((criterion) => _buildScoreSlider(
              criterion['key'],
              criterion['label'],
              criterion['weight'],
            )),

            const SizedBox(height: 32),

            // AI Analysis Card
            Card(
              color: Colors.blue[50],
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.psychology, color: Color(0xFF8B1538)),
                        const SizedBox(width: 8),
                        const Text(
                          'AI Analysis',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildScoreDisplay(),
                    const SizedBox(height: 16),
                    _buildRecommendation(),
                    if (_aiAnalysis != null) ...[
                      const SizedBox(height: 16),
                      _buildStrengthsWeaknesses(),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Admin Feedback
            const Text(
              'Admin Feedback / Advice',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _feedbackController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Write a message or advice for the applicant...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF8B1538), width: 2),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Approve / Reject buttons (locked based on recommendation)
            _buildDecisionButtons(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildDecisionButtons() {
    // Approve is only unlocked if score >= 55 (Conditionally Recommended or higher)
    final canApprove = _totalScore >= 55;
    final currentStatus = widget.applicationData['status'] ?? 'pending';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Decision',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (!canApprove && _totalScore > 0)
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.red[50],
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.lock, color: Colors.red[400], size: 18),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Approve is locked. Score must be at least 55 (Conditionally Recommended) to approve.',
                    style: TextStyle(fontSize: 13, color: Colors.red),
                  ),
                ),
              ],
            ),
          ),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: canApprove && currentStatus != 'approved'
                    ? () => _updateStatus('approved')
                    : null,
                icon: const Icon(Icons.check_circle),
                label: const Text('APPROVE'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  disabledBackgroundColor: Colors.grey[300],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: currentStatus != 'rejected'
                    ? () => _updateStatus('rejected')
                    : null,
                icon: const Icon(Icons.cancel),
                label: const Text('REJECT'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  disabledBackgroundColor: Colors.grey[300],
                ),
              ),
            ),
          ],
        ),
        if (currentStatus != 'pending')
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Current status: ${currentStatus.toUpperCase()}',
              style: TextStyle(
                color: currentStatus == 'approved' ? Colors.green : Colors.red,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _updateStatus(String status) async {
    setState(() => _isLoading = true);
    try {
      await _firestore
          .collection('applications')
          .doc(widget.applicationId)
          .update({'status': status});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Application ${status.toUpperCase()}'),
            backgroundColor: status == 'approved' ? Colors.green : Colors.red,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildScoreSlider(String key, String label, double weight) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '${_scores[key]?.toStringAsFixed(0) ?? "0"}/25',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _getScoreColor(_scores[key] ?? 0),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Slider(
              value: _scores[key] ?? 0,
              min: 0,
              max: 25,
              divisions: 25,
              activeColor: const Color(0xFF8B1538),
              label: _scores[key]?.toStringAsFixed(0),
              onChanged: (value) {
                setState(() {
                  _scores[key] = value;
                  _calculateScore();
                });
              },
            ),
            Text(
              'Weight: ${(weight * 100).toStringAsFixed(0)}%',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreDisplay() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF8B1538), width: 2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Total Score:',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text(
            '${_totalScore.toStringAsFixed(1)}/100',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: _getScoreColor(_totalScore),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendation() {
    Color color;
    IconData icon;
    
    switch (_recommendation) {
      case 'Highly Recommended':
        color = Colors.green;
        icon = Icons.star;
        break;
      case 'Recommended':
        color = Colors.blue;
        icon = Icons.thumb_up;
        break;
      case 'Conditionally Recommended':
        color = Colors.orange;
        icon = Icons.help_outline;
        break;
      case 'For Consideration':
        color = Colors.amber;
        icon = Icons.info_outline;
        break;
      default: // Not Recommended
        color = Colors.red;
        icon = Icons.thumb_down;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 2),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AI Recommendation:',
                  style: TextStyle(fontSize: 12),
                ),
                Text(
                  _recommendation,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStrengthsWeaknesses() {
    final strengths = _aiAnalysis?['strengths'] as List? ?? [];
    final weaknesses = _aiAnalysis?['weaknesses'] as List? ?? [];
    final suggestions = _aiAnalysis?['suggestions'] as List? ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (strengths.isNotEmpty) ...[
          const Text(
            'Strengths:',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
          ),
          ...strengths.map((s) => Padding(
            padding: const EdgeInsets.only(left: 16, top: 4),
            child: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 16),
                const SizedBox(width: 8),
                Expanded(child: Text(s)),
              ],
            ),
          )),
          const SizedBox(height: 12),
        ],
        if (weaknesses.isNotEmpty) ...[
          const Text(
            'Areas for Improvement:',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange),
          ),
          ...List.generate(weaknesses.length, (i) {
            return Padding(
              padding: const EdgeInsets.only(left: 16, top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.info, color: Colors.orange, size: 16),
                      const SizedBox(width: 8),
                      Expanded(child: Text(weaknesses[i])),
                    ],
                  ),
                  if (i < suggestions.length)
                    Padding(
                      padding: const EdgeInsets.only(left: 24, top: 2),
                      child: Text(
                        '💡 ${suggestions[i]}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  Color _getScoreColor(double score) {
    if (score >= 20 || score >= 85) return Colors.green;
    if (score >= 15 || score >= 70) return Colors.blue;
    if (score >= 10 || score >= 55) return Colors.orange;
    return Colors.red;
  }
}
