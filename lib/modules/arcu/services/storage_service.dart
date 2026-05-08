import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';

/// Handles all file uploads to Firebase Storage.
/// Returns a public download URL — store this URL in Firestore, not the raw bytes.
class StorageService {
  static final _storage = FirebaseStorage.instance;

  /// Upload profile picture for a user.
  /// Returns the download URL string, or null on failure.
  static Future<String?> uploadProfilePicture({
    required String userId,
    required Uint8List imageBytes,
  }) async {
    try {
      final ref = _storage.ref().child('profile_pictures/$userId.png');
      final uploadTask = await ref.putData(
        imageBytes,
        SettableMetadata(contentType: 'image/png'),
      );
      return await uploadTask.ref.getDownloadURL();
    } catch (e) {
      print('StorageService.uploadProfilePicture error: $e');
      return null;
    }
  }

  /// Upload any file (CV, media, etc.) and return its download URL.
  static Future<String?> uploadFile({
    required String path,
    required Uint8List bytes,
    String contentType = 'application/octet-stream',
  }) async {
    try {
      final ref = _storage.ref().child(path);
      final uploadTask = await ref.putData(
        bytes,
        SettableMetadata(contentType: contentType),
      );
      return await uploadTask.ref.getDownloadURL();
    } catch (e) {
      print('StorageService.uploadFile error: $e');
      return null;
    }
  }

  /// Delete a file from Storage by its full URL.
  static Future<void> deleteByUrl(String url) async {
    try {
      await _storage.refFromURL(url).delete();
    } catch (e) {
      print('StorageService.deleteByUrl error: $e');
    }
  }
}
