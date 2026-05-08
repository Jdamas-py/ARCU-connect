import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path_provider/path_provider.dart';

import 'cor_schedule_service.dart';

class CORScheduleOCRService {
  /// Runs on-device OCR and returns extracted class slots + a user-friendly error.
  static Future<(List<ClassSlot>, String?)> parseCORWithOCR(Uint8List imageBytes) async {
    try {
      final tmp = await getTemporaryDirectory();
      final f = File('${tmp.path}/cor_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await f.writeAsBytes(imageBytes, flush: true);

      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final input = InputImage.fromFilePath(f.path);

      final recognized = await recognizer.processImage(input);
      await recognizer.close();

      final rawText = recognized.text;
      if (rawText.trim().isEmpty) {
        return (<ClassSlot>[], 'OCR could not read any text from the image. Try a clearer photo.');
      }

      final slots = _extractSlotsFromText(rawText);
      if (slots.isEmpty) {
        return (
          <ClassSlot>[],
          'OCR read the image but could not detect schedule rows (days + time ranges). Try a clearer photo or enter manually.'
        );
      }

      return (slots, null);
    } catch (e) {
      return (<ClassSlot>[], 'OCR error: $e');
    }
  }

  static List<ClassSlot> _extractSlotsFromText(String text) {
    final lines = text
        .split(RegExp(r'[\r\n]+'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final slots = <ClassSlot>[];
    String lastSubjectCode = '';
    String lastSubjectTitle = '';

    // Regex that finds ALL schedule entries in a line (handles multiple per line)
    // Matches: "M 9:00 AM - 12:00 PM", "TTH 1:00 PM - 2:30 PM", "TH 7:00 AM - 10:00 AM"
    final scheduleRe = RegExp(
      r'\b(TTHS|MWF|TTH|MTH|WF|MW|TH|SU|[MTWFS])\s+'
      r'(\d{1,2}(?::\d{2})?\s*(?:AM|PM))\s*[-–]\s*(\d{1,2}(?::\d{2})?\s*(?:AM|PM))',
    );

    for (final line in lines) {
      // Normalise but BEFORE stripping room codes, extract schedule first
      final normalized = _normalizeLine(line);

      // Strip room codes (e.g. ITB-204, MSC-01, ITB204) BEFORE subject code detection
      // Room codes: 2-3 uppercase letters + optional dash + 2-3 digits
      final cleanedForCode = normalized.replaceAll(
          RegExp(r'\b[A-Z]{2,4}-?\d{2,3}\b'), '');

      // Update subject code if this line has one (use cleaned version)
      final codeFromLine = _findSubjectCode(cleanedForCode);
      if (codeFromLine != null) {
        lastSubjectCode = codeFromLine;
        lastSubjectTitle = '';
      }

      // Find ALL schedule patterns in the original normalized line
      final matches = scheduleRe.allMatches(normalized).toList();
      if (matches.isEmpty) continue;

      for (final m in matches) {
        final dayToken = m.group(1)!;
        final startStr = m.group(2)!;
        final endStr = m.group(3)!;

        final start = CORScheduleService.parseTimeToMinutes(startStr);
        final end = CORScheduleService.parseTimeToMinutes(endStr);

        if (start == null || end == null || end <= start) continue;

        final expandedDays = _expandDayToken(dayToken);
        for (final day in expandedDays) {
          slots.add(ClassSlot(
            subjectCode: lastSubjectCode,
            subjectTitle: lastSubjectTitle,
            day: day,
            startMinutes: start,
            endMinutes: end,
          ));
        }
      }
    }

    // Deduplicate exact repeats only
    final seen = <String>{};
    final deduped = <ClassSlot>[];
    for (final s in slots) {
      final key = '${s.subjectCode}|${s.day}|${s.startMinutes}|${s.endMinutes}';
      if (seen.add(key)) deduped.add(s);
    }

    // Sort by day order then by start time
    const dayOrder = {
      'Monday': 0, 'Tuesday': 1, 'Wednesday': 2,
      'Thursday': 3, 'Friday': 4, 'Saturday': 5, 'Sunday': 6,
    };
    deduped.sort((a, b) {
      final dayDiff = (dayOrder[a.day] ?? 7) - (dayOrder[b.day] ?? 7);
      if (dayDiff != 0) return dayDiff;
      return a.startMinutes - b.startMinutes;
    });

    return deduped;
  }

  static String _normalizeLine(String s) {
    return s
        .replaceAll('\u00A0', ' ')
        .replaceAll('/', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .toUpperCase();
  }

  static String? _findSubjectCode(String line) {
    // Match codes WITH digits: IT321, CS101, MATH201A
    final withDigits = RegExp(r'\b[A-Z]{2,8}\d{2,4}[A-Z]?\b').firstMatch(line);
    if (withDigits != null) return withDigits.group(0)!;

    // Match codes WITHOUT digits but 4+ uppercase letters: PICPE, NSTP, PATHFIT
    // Exclude common non-subject words
    const skip = {'TTHS', 'MWF', 'TTH', 'MTH', 'WF', 'MW', 'TH', 'SU',
        'AM', 'PM', 'MSC', 'ITB', 'LEC', 'LAB', 'SEC', 'ROOM', 'BSIT',
        'BSCS', 'BSCE', 'BSEE', 'BSME', 'BSBA', 'BEED', 'BSED', 'THE',
        'AND', 'FOR', 'WITH', 'FROM', 'UNIT', 'UNITS', 'TOTAL', 'CREDIT'};
    final noDigits = RegExp(r'\b[A-Z]{4,8}\b');
    for (final m in noDigits.allMatches(line)) {
      final candidate = m.group(0)!;
      if (!skip.contains(candidate)) return candidate;
    }
    return null;
  }

  static List<String> _expandDayToken(String token) {
    switch (token) {
      case 'M':   return const ['Monday'];
      case 'T':   return const ['Tuesday'];
      case 'W':   return const ['Wednesday'];
      case 'TH':  return const ['Thursday'];
      case 'F':   return const ['Friday'];
      case 'S':   return const ['Saturday'];
      case 'SU':  return const ['Sunday'];
      case 'MW':  return const ['Monday', 'Wednesday'];
      case 'MWF': return const ['Monday', 'Wednesday', 'Friday'];
      case 'TTH': return const ['Tuesday', 'Thursday'];
      case 'TTHS':return const ['Tuesday', 'Thursday', 'Saturday'];
      case 'MTH': return const ['Monday', 'Thursday'];
      case 'WF':  return const ['Wednesday', 'Friday'];
      default:    return const [];
    }
  }
}

