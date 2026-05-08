import 'package:cloud_firestore/cloud_firestore.dart';

class ApiService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Get all events
  static Future<List<dynamic>> getEvents({String? status}) async {
    try {
      Query query = _firestore.collection('events');
      
      if (status != null && status != 'all') {
        query = query.where('status', isEqualTo: status);
      }
      
      final snapshot = await query.get();
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      print('Error fetching events: $e');
      return []; // Return empty list instead of throwing
    }
  }
  
  // Get all clubs
  static Future<List<dynamic>> getClubs() async {
    try {
      final snapshot = await _firestore.collection('clubs').get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        // Map Firebase fields to expected format
        return {
          'id': doc.id,
          'name': data['name'] ?? '',
          'club_type': data['clubType'] ?? '',
          'description': data['description'] ?? '',
          'image_url': data['imageUrl'] ?? '',
          'members_count': data['memberCount'] ?? 0,
          'requirements': data['requirements'] ?? {},
        };
      }).toList();
    } catch (e) {
      print('Error fetching clubs: $e');
      return []; // Return empty list instead of throwing
    }
  }
  
  // Get all announcements
  static Future<List<dynamic>> getAnnouncements({String? club}) async {
    try {
      Query query = _firestore.collection('announcements');
      
      if (club != null && club != 'all') {
        query = query.where('clubId', isEqualTo: club);
      }
      
      query = query.orderBy('createdAt', descending: true);
      
      final snapshot = await query.get();
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        // Map to expected format
        return {
          'id': doc.id,
          'title': data['title'] ?? '',
          'body': data['content'] ?? '',
          'club': data['clubName'] ?? '',
          'clubId': data['clubId'] ?? '',
          'priority': data['priority'] ?? 'normal',
          'created_at': data['createdAt']?.toDate().toString() ?? '',
        };
      }).toList();
    } catch (e) {
      print('Error fetching announcements: $e');
      return []; // Return empty list instead of throwing
    }
  }
  
  // Submit feedback
  static Future<bool> submitFeedback(String name, String email, String message) async {
    try {
      await _firestore.collection('feedback').add({
        'name': name,
        'email': email,
        'message': message,
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'pending',
      });
      return true;
    } catch (e) {
      print('Error submitting feedback: $e');
      return false;
    }
  }
  
  // Get messages for a user
  static Future<Map<String, dynamic>> getMessages(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('messages')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();
      
      final messages = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
      
      final unreadCount = messages.where((m) => m['isRead'] == false).length;
      
      return {
        'messages': messages,
        'unread_count': unreadCount,
      };
    } catch (e) {
      print('Error fetching messages: $e');
      return {
        'messages': [],
        'unread_count': 0,
      };
    }
  }
  
  // Mark message as read
  static Future<bool> markMessageAsRead(int messageId, String userId) async {
    try {
      await _firestore.collection('messages').doc(messageId.toString()).update({
        'isRead': true,
        'readAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      print('Error marking message as read: $e');
      return false;
    }
  }
  
  // Submit club application
  static Future<Map<String, dynamic>> submitClubApplication({
    required String userId,
    required int clubId,
    required String fullName,
    required String email,
    String? phone,
    String? reason,
    String? videoUrl,
  }) async {
    try {
      // Check if user already applied
      final existing = await _firestore
          .collection('applications')
          .where('userId', isEqualTo: userId)
          .where('clubId', isEqualTo: clubId.toString())
          .get();
      
      if (existing.docs.isNotEmpty) {
        final status = existing.docs.first.data()['status'];
        return {
          'success': false,
          'message': 'You already have an application for this club',
          'existing_status': status,
        };
      }
      
      // Create new application
      await _firestore.collection('applications').add({
        'userId': userId,
        'clubId': clubId.toString(),
        'fullName': fullName,
        'email': email,
        'phone': phone ?? '',
        'reason': reason ?? '',
        'videoUrl': videoUrl ?? '',
        'status': 'pending',
        'submittedAt': FieldValue.serverTimestamp(),
      });
      
      return {
        'success': true,
        'message': 'Application submitted successfully',
        'existing_status': null,
      };
    } catch (e) {
      print('Error submitting application: $e');
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
  
  // Get user's club applications
  static Future<List<dynamic>> getClubApplications(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('applications')
          .where('userId', isEqualTo: userId)
          .orderBy('submittedAt', descending: true)
          .get();
      
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      print('Error fetching applications: $e');
      return [];
    }
  }
  
  // Get student profile from Firestore
  static Future<Map<String, dynamic>> getStudentProfile(String studentId) async {
    try {
      final doc = await _firestore.collection('users').doc(studentId).get();
      
      if (doc.exists) {
        return doc.data() ?? {};
      } else {
        throw Exception('Profile not found');
      }
    } catch (e) {
      print('Error fetching profile: $e');
      throw Exception('Error: $e');
    }
  }
}
