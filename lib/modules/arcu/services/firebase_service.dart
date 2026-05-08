import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';

class FirebaseService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseStorage _storage = FirebaseStorage.instance;

  // Get current user
  static User? get currentUser => _auth.currentUser;

  // ==================== CLUBS ====================

  /// Get all clubs
  static Future<List<Map<String, dynamic>>> getClubs() async {
    try {
      final snapshot = await _firestore.collection('clubs').get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      print('Error getting clubs: $e');
      return [];
    }
  }

  /// Get club by ID
  static Future<Map<String, dynamic>?> getClub(String clubId) async {
    try {
      final doc = await _firestore.collection('clubs').doc(clubId).get();
      if (doc.exists) {
        final data = doc.data()!;
        data['id'] = doc.id;
        return data;
      }
      return null;
    } catch (e) {
      print('Error getting club: $e');
      return null;
    }
  }

  // ==================== APPLICATIONS ====================

  /// Submit club application
  static Future<Map<String, dynamic>> submitApplication({
    required String clubId,
    required String studentId,
    required String fullName,
    required String email,
    String? phone,
    String? skills,
    String? videoUrl,
    Map<String, dynamic>? cvAnalysis,
  }) async {
    try {
      final applicationData = {
        'clubId': clubId,
        'studentId': studentId,
        'fullName': fullName,
        'email': email,
        'phone': phone,
        'skills': skills,
        'videoUrl': videoUrl,
        'cvAnalysis': cvAnalysis,
        'status': 'pending',
        'submittedAt': FieldValue.serverTimestamp(),
      };

      final docRef = await _firestore.collection('applications').add(applicationData);

      return {
        'success': true,
        'applicationId': docRef.id,
        'message': 'Application submitted successfully',
      };
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
        'message': 'Failed to submit application',
      };
    }
  }

  /// Get user's applications
  static Future<List<Map<String, dynamic>>> getUserApplications(String studentId) async {
    try {
      final snapshot = await _firestore
          .collection('applications')
          .where('studentId', isEqualTo: studentId)
          .orderBy('submittedAt', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      print('Error getting applications: $e');
      return [];
    }
  }

  /// Get application by ID
  static Future<Map<String, dynamic>?> getApplication(String applicationId) async {
    try {
      final doc = await _firestore.collection('applications').doc(applicationId).get();
      if (doc.exists) {
        final data = doc.data()!;
        data['id'] = doc.id;
        return data;
      }
      return null;
    } catch (e) {
      print('Error getting application: $e');
      return null;
    }
  }

  // ==================== ANNOUNCEMENTS ====================

  /// Get all announcements
  static Future<List<Map<String, dynamic>>> getAnnouncements() async {
    try {
      final snapshot = await _firestore
          .collection('announcements')
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      print('Error getting announcements: $e');
      return [];
    }
  }

  /// Get announcements for specific club
  static Future<List<Map<String, dynamic>>> getClubAnnouncements(String clubId) async {
    try {
      final snapshot = await _firestore
          .collection('announcements')
          .where('clubId', isEqualTo: clubId)
          .orderBy('createdAt', descending: true)
          .limit(20)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      print('Error getting club announcements: $e');
      return [];
    }
  }

  /// Create announcement (admin only)
  static Future<Map<String, dynamic>> createAnnouncement({
    required String clubId,
    required String title,
    required String content,
    String priority = 'normal',
  }) async {
    try {
      final announcementData = {
        'clubId': clubId,
        'title': title,
        'content': content,
        'priority': priority,
        'createdAt': FieldValue.serverTimestamp(),
      };

      final docRef = await _firestore.collection('announcements').add(announcementData);

      return {
        'success': true,
        'announcementId': docRef.id,
        'message': 'Announcement created successfully',
      };
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
        'message': 'Failed to create announcement',
      };
    }
  }

  // ==================== STORAGE ====================

  /// Upload file to Firebase Storage
  static Future<String?> uploadFile({
    required File file,
    required String path,
  }) async {
    try {
      final ref = _storage.ref().child(path);
      final uploadTask = await ref.putFile(file);
      final downloadUrl = await uploadTask.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      print('Error uploading file: $e');
      return null;
    }
  }

  /// Upload application media (photo/video)
  static Future<String?> uploadApplicationMedia({
    required File file,
    required String studentId,
    required String clubId,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final extension = file.path.split('.').last;
    final path = 'applications/$studentId/$clubId/$timestamp.$extension';
    
    return await uploadFile(file: file, path: path);
  }

  // ==================== USER ====================

  /// Get user data
  static Future<Map<String, dynamic>?> getUserData(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (doc.exists) {
        return doc.data();
      }
      return null;
    } catch (e) {
      print('Error getting user data: $e');
      return null;
    }
  }

  /// Update user profile
  static Future<bool> updateUserProfile({
    required String userId,
    required Map<String, dynamic> data,
  }) async {
    try {
      await _firestore.collection('users').doc(userId).update(data);
      return true;
    } catch (e) {
      print('Error updating user profile: $e');
      return false;
    }
  }

  // ==================== REAL-TIME LISTENERS ====================

  /// Listen to clubs changes
  static Stream<List<Map<String, dynamic>>> clubsStream() {
    return _firestore.collection('clubs').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    });
  }

  /// Listen to announcements changes
  static Stream<List<Map<String, dynamic>>> announcementsStream() {
    return _firestore
        .collection('announcements')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    });
  }

  /// Listen to user's applications
  static Stream<List<Map<String, dynamic>>> userApplicationsStream(String studentId) {
    return _firestore
        .collection('applications')
        .where('studentId', isEqualTo: studentId)
        .orderBy('submittedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    });
  }
}
