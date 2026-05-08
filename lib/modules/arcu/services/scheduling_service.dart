import 'dart:convert';
import 'package:http/http.dart' as http;

/// Service for Genetic Algorithm-based conflict-free scheduling
class SchedulingService {
  static const String baseUrl = 'YOUR_FASTAPI_BACKEND_URL';
  
  /// Generates conflict-free schedule using Genetic Algorithm
  static Future<Map<String, dynamic>> generateOptimalSchedule({
    required String studentId,
    required List<Map<String, dynamic>> classSchedule,
    required int clubId,
    required List<String> preferredDays,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/scheduling/optimize'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'student_id': studentId,
          'class_schedule': classSchedule,
          'club_id': clubId,
          'preferred_days': preferredDays,
        }),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'optimal_slots': data['optimal_slots'],
          'conflict_score': data['conflict_score'], // 0 = conflict-free
          'facility_utilization': data['facility_utilization'],
          'computation_time': data['computation_time'],
        };
      } else {
        return {
          'success': false,
          'error': 'Failed to generate schedule',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }
  
  /// Checks for scheduling conflicts
  static Future<Map<String, dynamic>> checkConflicts({
    required String studentId,
    required String proposedTimeSlot,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/scheduling/check-conflicts'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'student_id': studentId,
          'proposed_time_slot': proposedTimeSlot,
        }),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'has_conflict': data['has_conflict'],
          'conflicts': data['conflicts'],
        };
      } else {
        return {
          'success': false,
          'error': 'Failed to check conflicts',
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
