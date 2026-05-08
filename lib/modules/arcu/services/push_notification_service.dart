import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

/// Handles all push notifications via OneSignal.
/// Students receive pop-up notifications on their phone for:
/// - Application accepted/rejected
/// - New club announcement
/// - New club event
class PushNotificationService {
  static const String _appId = '65e51bae-f1bb-46cb-8844-b80cbfbdebc1';
  static const String _restApiKey =
      'os_v2_app_mxsrxlxrxndmxccexagl7pplyffwfyk7uviuop5wjrtkutrfauqi4uhp7aozqdfm75o47hy3csfaqeax6lzosjsnfgassi6bxddwtfy';

  static final _firestore = FirebaseFirestore.instance;

  /// Initialize OneSignal — call this in main.dart
  static void initialize() {
    OneSignal.initialize(_appId);
    OneSignal.Notifications.requestPermission(true);
  }

  /// Link this device to the user's Firebase UID in OneSignal.
  /// This is more reliable than storing player IDs manually.
  static Future<void> savePlayerIdForUser(String userId) async {
    try {
      // Set external user ID — links this device to the Firebase UID
      await OneSignal.login(userId);
      print('OneSignal: logged in as $userId');

      // Also save the player ID as backup
      await Future.delayed(const Duration(seconds: 2));
      final playerId = await OneSignal.User.getOnesignalId();
      if (playerId != null && playerId.isNotEmpty) {
        await _firestore.collection('users').doc(userId).set(
          {'oneSignalPlayerId': playerId},
          SetOptions(merge: true),
        );
        print('OneSignal player ID saved: $playerId');
      }
    } catch (e) {
      print('PushNotificationService.savePlayerIdForUser error: $e');
    }
  }

  /// Send a push notification to a specific user by their Firebase UID.
  static Future<void> sendToUser({
    required String userId,
    required String title,
    required String body,
  }) async {
    try {
      // Use external_id targeting — sends to the device linked to this Firebase UID
      final response = await http.post(
        Uri.parse('https://onesignal.com/api/v1/notifications'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Basic $_restApiKey',
        },
        body: jsonEncode({
          'app_id': _appId,
          'include_aliases': {
            'external_id': [userId],
          },
          'target_channel': 'push',
          'headings': {'en': title},
          'contents': {'en': body},
          'android_accent_color': 'FF8B1A1A',
        }),
      );
      print('OneSignal sendToUser: ${response.statusCode} ${response.body}');

      // Fallback: also try player ID if external_id fails
      if (response.statusCode != 200) {
        final userDoc = await _firestore.collection('users').doc(userId).get();
        final playerId = userDoc.data()?['oneSignalPlayerId'] as String?;
        if (playerId != null && playerId.isNotEmpty) {
          await _sendPush(playerIds: [playerId], title: title, body: body);
        }
      }
    } catch (e) {
      print('PushNotificationService.sendToUser error: $e');
    }
  }

  /// Send a push notification to all members of a club.
  static Future<void> sendToClubMembers({
    required String clubId,
    required String title,
    required String body,
    String? excludeUserId,
  }) async {
    try {
      // Get all accepted members of this club
      final appsSnap = await _firestore
          .collection('applications')
          .where('clubId', isEqualTo: clubId)
          .where('status', isEqualTo: 'accepted')
          .get();

      final studentIds = appsSnap.docs
          .map((d) => (d.data()['studentId'] ?? d.data()['userId']) as String?)
          .where((id) => id != null && id.isNotEmpty && id != excludeUserId)
          .cast<String>()
          .toSet()
          .toList();

      if (studentIds.isEmpty) return;

      // Get player IDs for all these students
      final playerIds = <String>[];
      for (final uid in studentIds) {
        final doc = await _firestore.collection('users').doc(uid).get();
        final pid = doc.data()?['oneSignalPlayerId'] as String?;
        if (pid != null && pid.isNotEmpty) playerIds.add(pid);
      }

      if (playerIds.isEmpty) return;

      await _sendPush(playerIds: playerIds, title: title, body: body);
    } catch (e) {
      print('PushNotificationService.sendToClubMembers error: $e');
    }
  }

  /// Core method that calls OneSignal REST API
  static Future<void> _sendPush({
    required List<String> playerIds,
    required String title,
    required String body,
  }) async {
    final response = await http.post(
      Uri.parse('https://onesignal.com/api/v1/notifications'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Basic $_restApiKey',
      },
      body: jsonEncode({
        'app_id': _appId,
        'include_player_ids': playerIds,
        'headings': {'en': title},
        'contents': {'en': body},
        'android_accent_color': 'FF8B1A1A',
      }),
    );

    print('OneSignal response: ${response.statusCode} ${response.body}');
  }

  // ── Convenience methods ──────────────────────────────────

  static Future<void> notifyApplicationAccepted({
    required String studentId,
    required String clubName,
  }) async {
    await sendToUser(
      userId: studentId,
      title: 'Application Accepted! 🎉',
      body: 'Congratulations! You have been accepted to $clubName.',
    );
  }

  static Future<void> notifyApplicationRejected({
    required String studentId,
    required String clubName,
  }) async {
    await sendToUser(
      userId: studentId,
      title: 'Application Update',
      body: 'Your application to $clubName was not accepted this time. Keep trying!',
    );
  }

  static Future<void> notifyNewAnnouncement({
    required String clubId,
    required String clubName,
    required String announcementTitle,
    String? moderatorId,
  }) async {
    await sendToClubMembers(
      clubId: clubId,
      title: '📢 $clubName',
      body: announcementTitle,
      excludeUserId: moderatorId,
    );
  }

  static Future<void> notifyNewEvent({
    required String clubId,
    required String clubName,
    required String eventTitle,
    String? moderatorId,
  }) async {
    await sendToClubMembers(
      clubId: clubId,
      title: '📅 New Event — $clubName',
      body: eventTitle,
      excludeUserId: moderatorId,
    );
  }
}
