import 'package:flutter/material.dart';

class CVAnalysisResultPage extends StatelessWidget {
  final String clubName;
  final Map<String, dynamic> cvAnalysis;
  final Map<String, dynamic> screeningResult;

  const CVAnalysisResultPage({
    super.key,
    required this.clubName,
    required this.cvAnalysis,
    required this.screeningResult,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final String status = screeningResult['status'];
    final Color statusColor = _getStatusColor(status);

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Analysis Results'),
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildStatusCard(statusColor, status, isDark),
              const SizedBox(height: 24),
              _buildAnalysisDetails(isDark),
              const SizedBox(height: 24),
              _buildFeedbackSection(isDark),
              const SizedBox(height: 32),
              _buildActionButtons(context, status),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusCard(Color statusColor, String status, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: statusColor, width: 2),
      ),
      child: Column(
        children: [
          Icon(
            _getStatusIcon(status),
            size: 64,
            color: statusColor,
          ),
          const SizedBox(height: 16),
          Text(
            _getStatusTitle(status),
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Score: ${screeningResult['score']}/100',
            style: TextStyle(
              fontSize: 18,
              color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalysisDetails(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade800 : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Analysis Details',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          if (cvAnalysis.containsKey('height_cm'))
            _buildDetailRow(
              'Height',
              '${cvAnalysis['height_cm']} cm',
              Icons.height,
              isDark,
            ),
          if (cvAnalysis.containsKey('weight_kg'))
            _buildDetailRow(
              'Weight',
              '${cvAnalysis['weight_kg']} kg',
              Icons.monitor_weight,
              isDark,
            ),
          if (cvAnalysis.containsKey('posture_score'))
            _buildDetailRow(
              'Posture Score',
              '${(cvAnalysis['posture_score'] * 100).toStringAsFixed(1)}%',
              Icons.accessibility_new,
              isDark,
            ),
          if (cvAnalysis.containsKey('sync_score'))
            _buildDetailRow(
              'Sync Score',
              '${(cvAnalysis['sync_score'] * 100).toStringAsFixed(1)}%',
              Icons.sync,
              isDark,
            ),
          if (cvAnalysis.containsKey('vocal_range'))
            _buildDetailRow(
              'Vocal Range',
              cvAnalysis['vocal_range'],
              Icons.music_note,
              isDark,
            ),
          if (cvAnalysis.containsKey('pitch_accuracy'))
            _buildDetailRow(
              'Pitch Accuracy',
              '${(cvAnalysis['pitch_accuracy'] * 100).toStringAsFixed(1)}%',
              Icons.tune,
              isDark,
            ),
          _buildDetailRow(
            'Confidence',
            '${(cvAnalysis['confidence'] * 100).toStringAsFixed(1)}%',
            Icons.verified,
            isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackSection(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade800 : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Feedback',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            screeningResult['feedback'] ?? 'No feedback available',
            style: TextStyle(
              fontSize: 16,
              color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, String status) {
    if (status == 'qualified') {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () {
            // Continue to schedule selection
            Navigator.pop(context);
          },
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            backgroundColor: Colors.green,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text(
            'Continue to Schedule Selection',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
      );
    } else if (status == 'borderline') {
      return Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                // Retake photo/video
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.orange,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Retake Photo/Video',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {
                // Submit anyway for manual review
                Navigator.pop(context);
              },
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: const BorderSide(color: Colors.orange),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Submit for Manual Review',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      );
    } else {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
          },
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            backgroundColor: Colors.red,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text(
            'Try Again',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
      );
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'qualified':
        return Colors.green;
      case 'borderline':
        return Colors.orange;
      case 'not_qualified':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'qualified':
        return Icons.check_circle;
      case 'borderline':
        return Icons.warning;
      case 'not_qualified':
        return Icons.cancel;
      default:
        return Icons.help;
    }
  }

  String _getStatusTitle(String status) {
    switch (status) {
      case 'qualified':
        return 'Qualified!';
      case 'borderline':
        return 'Borderline';
      case 'not_qualified':
        return 'Not Qualified';
      default:
        return 'Unknown';
    }
  }
}
