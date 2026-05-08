import 'dart:convert';
import 'package:http/http.dart' as http;

/// Service for Talent Analytics using K-Means Clustering
/// Creates "Talent DNA" profiles for students
class TalentAnalyticsService {
  static const String baseUrl = 'YOUR_FASTAPI_BACKEND_URL';
  
  /// Creates Talent DNA profile using K-Means clustering
  static Future<Map<String, dynamic>> createTalentDNA({
    required String studentId,
    required Map<String, dynamic> performanceData,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/talent/create-dna'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'student_id': studentId,
          'performance_data': performanceData,
        }),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'talent_dna': {
            'cluster_id': data['cluster_id'],
            'talent_category': data['talent_category'],
            'skill_scores': data['skill_scores'],
            'strengths': data['strengths'],
            'recommended_roles': data['recommended_roles'],
          },
          'silhouette_score': data['silhouette_score'],
        };
      } else {
        return {
          'success': false,
          'error': 'Failed to create Talent DNA',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }
  
  /// Gets role recommendations based on Talent DNA
  static Future<Map<String, dynamic>> getRoleRecommendations({
    required String studentId,
    required int clubId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/talent/recommendations/$studentId/$clubId'),
        headers: {'Content-Type': 'application/json'},
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'recommended_roles': data['recommended_roles'],
          'compatibility_score': data['compatibility_score'],
          'similar_members': data['similar_members'],
        };
      } else {
        return {
          'success': false,
          'error': 'Failed to get recommendations',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }
  
  /// Gets Talent DNA profile
  static Future<Map<String, dynamic>> getTalentProfile({
    required String studentId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/talent/profile/$studentId'),
        headers: {'Content-Type': 'application/json'},
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'profile': data['profile'],
        };
      } else {
        return {
          'success': false,
          'error': 'Failed to get talent profile',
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
