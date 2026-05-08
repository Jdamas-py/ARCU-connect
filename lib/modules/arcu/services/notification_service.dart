import 'package:cloud_firestore/cloud_firestore.dart';

/// Sends in-app notifications by writing to the 'notifications' collection.
/// The student's app reads this collection in real-time.
/// For push notifications (FCM), a Cloud Function would be needed server-side.
class NotificationService {
  static final _firestore = FirebaseFirestore.instance;

  /// Send a notification to a specific user.
  static Future<void> sendToUser({
    required String userId,
    required String title,
    required String body,
    String type = 'general',
    Map<String, dynamic>? data,
  }) async {
    try {
      await _firestore.collection('notifications').add({
        'userId': userId,
        'title': title,
        'body': body,
        'type': type,
        'data': data ?? {},
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('NotificationService.sendToUser error: $e');
    }
  }

  /// Notify student that their application was accepted.
  static Future<void> notifyApplicationAccepted({
    required String studentId,
    required String clubName,
    required String applicationId,
  }) async {
    await sendToUser(
      userId: studentId,
      title: 'Application Accepted! 🎉',
      body: 'Congratulations! Your application to $clubName has been accepted.',
      type: 'application_accepted',
      data: {'applicationId': applicationId, 'clubName': clubName},
    );
  }

  /// Notify student that their application was rejected.
  static Future<void> notifyApplicationRejected({
    required String studentId,
    required String clubName,
    required String applicationId,
  }) async {
    await sendToUser(
      userId: studentId,
      title: 'Application Update',
      body: 'Your application to $clubName was not accepted this time. Keep trying!',
      type: 'application_rejected',
      data: {'applicationId': applicationId, 'clubName': clubName},
    );
  }

  /// Get unread notification count for a user (stream).
  static Stream<int> unreadCountStream(String userId) {
    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .where('read', isEqualTo: false)
        .snapshots()
        .map((snap) => snap.docs.length);
  }

  /// Get all notifications for a user (stream).
  static Stream<List<Map<String, dynamic>>> notificationsStream(String userId) {
    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs.map((d) {
              final data = d.data();
              data['id'] = d.id;
              return data;
            }).toList());
  }

  /// Mark a notification as read.
  static Future<void> markRead(String notificationId) async {
    await _firestore
        .collection('notifications')
        .doc(notificationId)
        .update({'read': true});
  }

  /// Mark all notifications as read for a user.
  static Future<void> markAllRead(String userId) async {
    final snap = await _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .where('read', isEqualTo: false)
        .get();
    final batch = _firestore.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'read': true});
    }
    await batch.commit();
  }
}
