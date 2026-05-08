import 'dart:convert';
import 'package:http/http.dart' as http;

/// Service for NLP-driven Smart Hub
/// Aggregates and personalizes announcements
class SmartHubService {
  static const String baseUrl = 'YOUR_FASTAPI_BACKEND_URL';
  
  /// Gets personalized announcement feed
  static Future<Map<String, dynamic>> getPersonalizedFeed({
    required String studentId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/smart-hub/feed/$studentId'),
        headers: {'Content-Type': 'application/json'},
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'announcements': data['announcements'],
          'events': data['events'],
          'personalized_recommendations': data['recommendations'],
        };
      } else {
        return {
          'success': false,
          'error': 'Failed to get feed',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }
  
  /// De-duplicates and aggregates announcements
  static Future<Map<String, dynamic>> aggregateAnnouncements({
    required List<String> sources,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/smart-hub/aggregate'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'sources': sources,
        }),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'aggregated_announcements': data['aggregated'],
          'duplicates_removed': data['duplicates_removed'],
        };
      } else {
        return {
          'success': false,
          'error': 'Failed to aggregate',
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
