import 'dart:convert';
import 'package:http/http.dart' as http;

/// Service for Computer Vision-based applicant verification
/// Analyzes photos/videos to extract height, weight, and talent metrics
class CVAnalysisService {
  static const String baseUrl = 'YOUR_FASTAPI_BACKEND_URL';
  
  /// Analyzes uploaded photo for Fashion Icon / LGDC (modeling/dance)
  /// Returns height, weight, posture score
  static Future<Map<String, dynamic>> analyzePoseAndBody({
    required String mediaUrl,
    required String clubType, // 'fashion' or 'dance'
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/cv/analyze-pose'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'media_url': mediaUrl,
          'club_type': clubType,
        }),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'height_cm': data['height_cm'],
          'weight_kg': data['weight_kg'],
          'posture_score': data['posture_score'],
          'sync_score': data['sync_score'], // for dance
          'confidence': data['confidence'],
          'landmarks_detected': data['landmarks_detected'],
        };
      } else {
        return {
          'success': false,
          'error': 'Failed to analyze media',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }
  
  /// Analyzes audio for G-Cleff / Himig Malaya (vocal/music)
  /// Returns vocal range, pitch accuracy
  static Future<Map<String, dynamic>> analyzeVocalRange({
    required String audioUrl,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/cv/analyze-audio'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'audio_url': audioUrl,
        }),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'vocal_range': data['vocal_range'], // e.g., "Soprano", "Tenor"
          'pitch_accuracy': data['pitch_accuracy'],
          'frequency_range': data['frequency_range'],
          'confidence': data['confidence'],
        };
      } else {
        return {
          'success': false,
          'error': 'Failed to analyze audio',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }
  
  /// Gets preliminary screening result
  /// Compares CV analysis with club requirements
  static Future<Map<String, dynamic>> getPreliminaryScreening({
    required int clubId,
    required Map<String, dynamic> cvAnalysis,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/screening/preliminary'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'club_id': clubId,
          'cv_analysis': cvAnalysis,
        }),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'status': data['status'], // 'qualified', 'borderline', 'not_qualified'
          'score': data['score'],
          'feedback': data['feedback'],
          'meets_requirements': data['meets_requirements'],
        };
      } else {
        return {
          'success': false,
          'error': 'Failed to get screening result',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }
}
