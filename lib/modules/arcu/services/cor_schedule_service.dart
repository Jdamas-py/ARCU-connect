import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path_provider/path_provider.dart';

/// A single class schedule slot.
class ClassSlot {
  final String subjectCode;
  final String subjectTitle;
  final String day;
  final int startMinutes;
  final int endMinutes;

  ClassSlot({
    required this.subjectCode,
    required this.subjectTitle,
    required this.day,
    required this.startMinutes,
    required this.endMinutes,
  });

  factory ClassSlot.fromMap(Map<String, dynamic> m) => ClassSlot(
        subjectCode: m['subjectCode'] ?? '',
        subjectTitle: m['subjectTitle'] ?? '',
        day: m['day'] ?? '',
        startMinutes: (m['startMinutes'] as num?)?.toInt() ?? 0,
        endMinutes: (m['endMinutes'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toMap() => {
        'subjectCode': subjectCode,
        'subjectTitle': subjectTitle,
        'day': day,
        'startMinutes': startMinutes,
        'endMinutes': endMinutes,
      };

  String get timeLabel {
    String fmt(int mins) {
      final h = mins ~/ 60;
      final m = mins % 60;
      final period = h >= 12 ? 'PM' : 'AM';
      final hour = h > 12 ? h - 12 : (h == 0 ? 12 : h);
      return '$hour:${m.toString().padLeft(2, '0')} $period';
    }
    return '${fmt(startMinutes)} – ${fmt(endMinutes)}';
  }

  ClassSlot copyWith({
    String? subjectCode,
    String? subjectTitle,
    String? day,
    int? startMinutes,
    int? endMinutes,
  }) =>
      ClassSlot(
        subjectCode: subjectCode ?? this.subjectCode,
        subjectTitle: subjectTitle ?? this.subjectTitle,
        day: day ?? this.day,
        startMinutes: startMinutes ?? this.startMinutes,
        endMinutes: endMinutes ?? this.endMinutes,
      );
}

/// Availability result for one member.
class MemberAvailability {
  final String userId;
  final String fullName;
  final String email;
  final bool isAvailable;
  final List<ClassSlot> conflictingClasses;

  MemberAvailability({
    required this.userId,
    required this.fullName,
    required this.email,
    required this.isAvailable,
    required this.conflictingClasses,
  });
}

class CORScheduleService {
  // ── Day code → full day names ──────────────────────────────────────────────
  static const Map<String, List<String>> _dayCodes = {
    'MWF': ['Monday', 'Wednesday', 'Friday'],
    'TTh': ['Tuesday', 'Thursday'],
    'TThS': ['Tuesday', 'Thursday', 'Saturday'],
    'MW': ['Monday', 'Wednesday'],
    'WF': ['Wednesday', 'Friday'],
    'MTh': ['Monday', 'Thursday'],
    'Th': ['Thursday'],
    'Su': ['Sunday'],
    'M': ['Monday'],
    'T': ['Tuesday'],
    'W': ['Wednesday'],
    'F': ['Friday'],
    'S': ['Saturday'],
  };

  // ── OCR + parse ────────────────────────────────────────────────────────────

  /// Run ML Kit OCR on image bytes and extract schedule slots.
  /// Returns [List<ClassSlot>, String?] — errorMessage is null on success.
  static Future<List<dynamic>> parseCORImageRaw(Uint8List imageBytes,
      {bool debugMode = false}) async {
    File? tempFile;
    try {
      // Write bytes to a temp file so ML Kit can read it
      final dir = await getTemporaryDirectory();
      tempFile = File('${dir.path}/cor_ocr_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await tempFile.writeAsBytes(imageBytes);

      final inputImage = InputImage.fromFile(tempFile);
      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final RecognizedText result = await recognizer.processImage(inputImage);
      await recognizer.close();

      final fullText = result.text;

      // Debug: return raw OCR text so we can see what ML Kit actually read
      if (debugMode) {
        return [<ClassSlot>[], 'RAW OCR OUTPUT:\n\n$fullText'];
      }

      if (fullText.trim().isEmpty) {
        return [<ClassSlot>[], 'No text found in the image. Try a clearer photo.'];
      }

      final slots = _parseScheduleText(fullText);
      if (slots.isEmpty) {
        return [
          <ClassSlot>[],
          'Text was read but no schedule entries were found.\n\nMake sure the SCHEDULE/ROOM column is clearly visible.'
        ];
      }

      return [slots, null];
    } catch (e) {
      return [<ClassSlot>[], 'OCR error: $e'];
    } finally {
      try {
        await tempFile?.delete();
      } catch (_) {}
    }
  }

  /// Convenience: returns only slots.
  static Future<List<ClassSlot>> parseCORImage(Uint8List imageBytes) async {
    final result = await parseCORImageRaw(imageBytes);
    return result[0] as List<ClassSlot>;
  }

  /// Returns (slots, errorMessage).
  static Future<(List<ClassSlot>, String?)> parseCORImageWithError(
      Uint8List imageBytes, {bool debugMode = false}) async {
    final result = await parseCORImageRaw(imageBytes, debugMode: debugMode);
    return (result[0] as List<ClassSlot>, result[1] as String?);
  }

  // ── Schedule text parser ───────────────────────────────────────────────────

  /// Parse raw OCR text and extract ClassSlot entries.
  static List<ClassSlot> _parseScheduleText(String text) {
    final slots = <ClassSlot>[];

    // Normalise common OCR artifacts
    final normalised = text
        .replaceAll('–', '-')
        .replaceAll('—', '-')
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAll('/', ' ');

    final lines = normalised.split('\n');

    // Schedule pattern: day-code + time range, optional room code after
    // Handles: "M 9:00 AM - 12:00 PM", "TTh 1:00 PM - 2:30 PM MSC-05"
    // Also handles no-space AM/PM: "9:00AM - 12:00PM"
    final scheduleRe = RegExp(
      r'\b(MWF|TThS|TTh|MTh|WF|MW|Th|Su|[MTWFS])\s+'
      r'(\d{1,2}:\d{2}\s*[AP]M)\s*[-–]\s*(\d{1,2}:\d{2}\s*[AP]M)',
      caseSensitive: true,
    );

    // Subject code: starts with uppercase, 2-10 chars, optional digits
    // Matches: IT321, PICPE, FreeElec — but NOT day codes or room codes
    final subjectCodeRe = RegExp(r'\b([A-Z][A-Za-z]{1,9}\d{0,4})\b');

    // Words to never treat as subject codes
    final _skipWords = {
      'AM', 'PM', 'MSC', 'ITB', 'LEC', 'LAB', 'SEC', 'BSIT',
      'BSCS', 'BSCE', 'BSEE', 'BSME', 'BSBA', 'BEED', 'BSED',
      'MWF', 'TTh', 'TThS', 'MTh', 'WF', 'MW', 'Th', 'Su',
      'M', 'T', 'W', 'F', 'S',
    };

    String lastSubjectCode = '';
    String lastSubjectTitle = '';

    for (int i = 0; i < lines.length; i++) {
      final trimmed = lines[i].trim();
      if (trimmed.isEmpty) continue;

      final scheduleMatches = scheduleRe.allMatches(trimmed).toList();

      if (scheduleMatches.isEmpty) {
        // No schedule on this line — look for a subject code
        for (final codeMatch in subjectCodeRe.allMatches(trimmed)) {
          final candidate = codeMatch.group(1)!;
          if (_skipWords.contains(candidate)) continue;
          if (_dayCodes.containsKey(candidate)) continue;

          lastSubjectCode = candidate;

          // Title = text after the code, before any numbers
          final afterCode = trimmed.substring(codeMatch.end).trim();
          if (afterCode.isNotEmpty &&
              !RegExp(r'^\d').hasMatch(afterCode) &&
              afterCode.length > 2) {
            // Take up to the first run of 2+ spaces or end of line
            lastSubjectTitle =
                afterCode.split(RegExp(r'\s{2,}'))[0].trim();
          }
          break; // only take the first valid code per line
        }
        continue;
      }

      // Line has schedule entries — also check if a subject code appears
      // BEFORE the first schedule match on this same line
      for (final codeMatch in subjectCodeRe.allMatches(trimmed)) {
        final candidate = codeMatch.group(1)!;
        if (_skipWords.contains(candidate)) continue;
        if (_dayCodes.containsKey(candidate)) continue;
        if (codeMatch.start >= scheduleMatches.first.start) break;

        lastSubjectCode = candidate;
        final afterCode = trimmed.substring(codeMatch.end).trim();
        if (afterCode.isNotEmpty &&
            !RegExp(r'^\d').hasMatch(afterCode) &&
            afterCode.length > 2) {
          lastSubjectTitle = afterCode.split(RegExp(r'\s{2,}'))[0].trim();
        }
        break;
      }

      // Extract all schedule entries from this line
      for (final match in scheduleMatches) {
        final dayCode = match.group(1)!;
        final startStr = match.group(2)!.trim();
        final endStr = match.group(3)!.trim();

        final startMins = _parseTime(startStr);
        final endMins = _parseTime(endStr);
        if (startMins == null || endMins == null) continue;

        final days = _dayCodes[dayCode] ?? [_fullDayName(dayCode)];
        for (final day in days) {
          slots.add(ClassSlot(
            subjectCode: lastSubjectCode,
            subjectTitle: lastSubjectTitle,
            day: day,
            startMinutes: startMins,
            endMinutes: endMins,
          ));
        }
      }
    }

    // Remove exact duplicates only (same code + day + start + end)
    final seen = <String>{};
    return slots.where((s) {
      final key =
          '${s.subjectCode}|${s.day}|${s.startMinutes}|${s.endMinutes}';
      return seen.add(key);
    }).toList();
  }

  static String _fullDayName(String code) {
    const map = {
      'M': 'Monday', 'T': 'Tuesday', 'W': 'Wednesday',
      'Th': 'Thursday', 'F': 'Friday', 'S': 'Saturday', 'Su': 'Sunday',
    };
    return map[code] ?? code;
  }

  // ── Time parser ────────────────────────────────────────────────────────────

  static int? _parseTime(String timeStr) {
    try {
      final clean = timeStr.trim().toUpperCase().replaceAll(' ', '');
      final isPM = clean.contains('PM');
      final isAM = clean.contains('AM');
      final timePart = clean.replaceAll('AM', '').replaceAll('PM', '').trim();
      final parts = timePart.split(':');
      int hour = int.parse(parts[0].trim());
      int minute = parts.length > 1 ? int.parse(parts[1].trim()) : 0;
      if (isPM && hour != 12) hour += 12;
      if (isAM && hour == 12) hour = 0;
      return hour * 60 + minute;
    } catch (_) {
      return null;
    }
  }

  /// Public helper for manual entry time strings.
  static int? parseTimeToMinutes(String timeStr) => _parseTime(timeStr);

  // ── Firestore ──────────────────────────────────────────────────────────────

  static Future<void> saveSchedule(String userId, List<ClassSlot> slots) async {
    await FirebaseFirestore.instance.collection('users').doc(userId).update({
      'classSchedule': slots.map((s) => s.toMap()).toList(),
      'scheduleUpdatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<List<ClassSlot>> loadSchedule(String userId) async {
    final doc =
        await FirebaseFirestore.instance.collection('users').doc(userId).get();
    final raw = doc.data()?['classSchedule'] as List<dynamic>?;
    if (raw == null) return [];
    return raw.map((e) => ClassSlot.fromMap(e as Map<String, dynamic>)).toList();
  }

  // ── Availability check ─────────────────────────────────────────────────────

  static Future<List<MemberAvailability>> checkClubAvailability({
    required String clubId,
    required String clubName,
    required DateTime eventDate,
    required int eventStartMinutes,
    required int eventEndMinutes,
  }) async {
    final dayName = _weekdayName(eventDate.weekday);

    QuerySnapshot appSnap;
    try {
      appSnap = await FirebaseFirestore.instance
          .collection('applications')
          .where('clubId', isEqualTo: clubId)
          .where('status', isEqualTo: 'approved')
          .get();
      if (appSnap.docs.isEmpty && clubName.isNotEmpty) {
        appSnap = await FirebaseFirestore.instance
            .collection('applications')
            .where('clubName', isEqualTo: clubName)
            .where('status', isEqualTo: 'approved')
            .get();
      }
    } catch (_) {
      appSnap = await FirebaseFirestore.instance
          .collection('applications')
          .where('clubName', isEqualTo: clubName)
          .where('status', isEqualTo: 'approved')
          .get();
    }

    final results = <MemberAvailability>[];

    for (final appDoc in appSnap.docs) {
      final appData = appDoc.data() as Map<String, dynamic>;
      final userId = appData['userId'] ?? appData['studentId'] ?? '';
      if (userId.isEmpty) continue;

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();
      final userData = userDoc.data() ?? {};
      final fullName =
          userData['fullName'] ?? appData['fullName'] ?? 'Unknown';
      final email = userData['email'] ?? appData['email'] ?? '';

      final rawSchedule = userData['classSchedule'] as List<dynamic>?;
      if (rawSchedule == null || rawSchedule.isEmpty) {
        results.add(MemberAvailability(
          userId: userId,
          fullName: fullName,
          email: email,
          isAvailable: true,
          conflictingClasses: [],
        ));
        continue;
      }

      final schedule = rawSchedule
          .map((e) => ClassSlot.fromMap(e as Map<String, dynamic>))
          .toList();

      final conflicts = schedule.where((slot) {
        if (slot.day.toLowerCase() != dayName.toLowerCase()) return false;
        return slot.startMinutes < eventEndMinutes &&
            slot.endMinutes > eventStartMinutes;
      }).toList();

      results.add(MemberAvailability(
        userId: userId,
        fullName: fullName,
        email: email,
        isAvailable: conflicts.isEmpty,
        conflictingClasses: conflicts,
      ));
    }

    results.sort((a, b) {
      if (a.isAvailable && !b.isAvailable) return -1;
      if (!a.isAvailable && b.isAvailable) return 1;
      return a.fullName.compareTo(b.fullName);
    });

    return results;
  }

  static String _weekdayName(int weekday) {
    const names = [
      '',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    return names[weekday];
  }
}
