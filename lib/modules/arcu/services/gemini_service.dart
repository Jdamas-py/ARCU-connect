import 'dart:convert';
import 'package:http/http.dart' as http;

/// Real AI using Google Gemini API (gemini-1.5-flash).
/// Get your free API key at: https://aistudio.google.com/app/apikey
class GeminiService {
  // Replace with your actual Gemini API key
  static const String _apiKey = 'AIzaSyDtmU95ae_AKChfPmH4Rfhsd4UsE_6igwk';

  /// Exposed so other services (e.g. CORScheduleService) can reuse the same key.
  static String get apiKey => _apiKey;

  /// Model fallback list.
  /// Different API keys/projects can expose different model names.
  static const List<String> _modelFallback = <String>[
    // Newer families (if enabled)
    'gemini-2.0-flash',
    'gemini-2.0-flash-lite',
    // 1.5 families / aliases
    'gemini-1.5-flash-latest',
    'gemini-1.5-pro-latest',
    // Older alias still seen on some keys
    'gemini-pro',
  ];

  static String _endpointForModel(String model) =>
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent';

  static bool _isModelNotSupportedError(String body) {
    try {
      final decoded = jsonDecode(body);
      final msg = decoded is Map<String, dynamic>
          ? (decoded['error']?['message'] as String?)?.toLowerCase()
          : null;
      if (msg == null) return false;
      return msg.contains('not found for api version') ||
          msg.contains('is not supported for generatecontent') ||
          msg.contains('call listmodels');
    } catch (_) {
      return false;
    }
  }

  static Future<http.Response> postGenerateContentWithFallback({
    required Map<String, dynamic> body,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    http.Response? last;
    for (final model in _modelFallback) {
      final url = '${_endpointForModel(model)}?key=$_apiKey';
      try {
        final resp = await http
            .post(
              Uri.parse(url),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(body),
            )
            .timeout(timeout);

        last = resp;
        if (resp.statusCode == 200) return resp;

        // If this is a "model not found / not supported" error, try the next model.
        if (resp.statusCode == 404 || _isModelNotSupportedError(resp.body)) {
          continue;
        }

        // Other errors: don't hide them behind fallback retries.
        return resp;
      } catch (e) {
        // Network/timeouts: keep the last attempt and stop early.
        throw Exception('Network error: $e');
      }
    }
    return last ??
        http.Response(
          jsonEncode({
            'error': {
              'message':
                  'No available Gemini models worked for generateContent. Check API key / enabled models.'
            }
          }),
          404,
        );
  }

  /// Analyze a student's application and return an AI evaluation.
  /// Returns a map with: score (0-100), recommendation, strengths, weaknesses, feedback
  static Future<Map<String, dynamic>> analyzeApplication({
    required String clubName,
    required String clubDescription,
    required String applicantName,
    required String skills,
    required String whyJoin,
  }) async {
    if (_apiKey == 'YOUR_GEMINI_API_KEY') {
      // Return mock data if API key not set yet
      return _mockAnalysis(skills);
    }

    final prompt = '''
You are an evaluator for a student arts and culture club recruitment system called ARCU Connect.

Club: $clubName
Club Description: $clubDescription

Applicant: $applicantName
Skills/Talents: $skills
Why they want to join: $whyJoin

Evaluate this applicant for the club. Respond ONLY with valid JSON in this exact format:
{
  "score": <number 0-100>,
  "recommendation": "<one of: Highly Recommended, Recommended, Conditionally Recommended, Not Recommended>",
  "strengths": ["<strength 1>", "<strength 2>"],
  "weaknesses": ["<weakness 1>"],
  "feedback": "<2-3 sentence personalized feedback for the applicant>"
}
''';

    try {
      final response = await postGenerateContentWithFallback(
        timeout: const Duration(seconds: 30),
        body: {
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
          'generationConfig': {
            'temperature': 0.3,
            'maxOutputTokens': 512,
          },
        },
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final text = body['candidates'][0]['content']['parts'][0]['text'] as String;

        // Extract JSON from response (Gemini sometimes wraps in markdown)
        final jsonStr = text.replaceAll('```json', '').replaceAll('```', '').trim();
        final result = jsonDecode(jsonStr) as Map<String, dynamic>;
        result['aiPowered'] = true;
        return result;
      } else {
        print('Gemini API error: ${response.statusCode} ${response.body}');
        return _mockAnalysis(skills);
      }
    } catch (e) {
      print('GeminiService.analyzeApplication error: $e');
      return _mockAnalysis(skills);
    }
  }

  /// Generate personalized rejection feedback for a student.
  static Future<String> generateRejectionFeedback({
    required String clubName,
    required String applicantName,
    required String skills,
  }) async {
    if (_apiKey == 'YOUR_GEMINI_API_KEY') {
      return 'Thank you for applying to $clubName. While your application was not selected this time, we encourage you to continue developing your skills and apply again in the future.';
    }

    final prompt = '''
Write a short, encouraging rejection message (2-3 sentences) for a student named $applicantName 
who applied to the $clubName club with skills: $skills.
Be kind, specific, and motivating. Do not use generic phrases.
''';

    try {
      final response = await postGenerateContentWithFallback(
        timeout: const Duration(seconds: 30),
        body: {
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
          'generationConfig': {'temperature': 0.7, 'maxOutputTokens': 200},
        },
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        return body['candidates'][0]['content']['parts'][0]['text'] as String;
      }
    } catch (e) {
      print('GeminiService.generateRejectionFeedback error: $e');
    }
    return 'Thank you for applying to $clubName. Keep developing your talents and try again!';
  }

  /// Fallback mock analysis when API key is not configured.
  static Map<String, dynamic> _mockAnalysis(String skills) {
    final hasSkills = skills.isNotEmpty;
    return {
      'score': hasSkills ? 72.0 : 45.0,
      'recommendation': hasSkills ? 'Recommended' : 'Conditionally Recommended',
      'strengths': hasSkills ? ['Shows relevant skills', 'Motivated applicant'] : ['Shows interest'],
      'weaknesses': ['API key not configured — set up Gemini for real AI analysis'],
      'feedback': 'This is a placeholder evaluation. Configure your Gemini API key in GeminiService to enable real AI-powered analysis.',
      'aiPowered': false,
    };
  }
}
