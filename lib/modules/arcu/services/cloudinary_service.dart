import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'dart:convert';

/// Cloudinary media upload service.
/// Uses unsigned upload preset — no API secret exposed in app code.
class CloudinaryService {
  static const String _cloudName = 'dqulbfuch';

  // ⚠️ Replace with your unsigned upload preset name from:
  // Cloudinary Dashboard → Settings → Upload → Upload Presets
  static const String _uploadPreset = 'Arcu Connect';

  static const String _uploadUrl =
      'https://api.cloudinary.com/v1_1/$_cloudName';

  /// Upload a video file to Cloudinary.
  /// Returns the secure URL of the uploaded video, or null on failure.
  static Future<CloudinaryUploadResult> uploadVideo(
    File videoFile, {
    void Function(double progress)? onProgress,
  }) async {
    return _upload(
      file: videoFile,
      resourceType: 'video',
      onProgress: onProgress,
    );
  }

  /// Upload an image file to Cloudinary.
  /// Returns the secure URL of the uploaded image, or null on failure.
  static Future<CloudinaryUploadResult> uploadImage(
    File imageFile, {
    void Function(double progress)? onProgress,
  }) async {
    return _upload(
      file: imageFile,
      resourceType: 'image',
      onProgress: onProgress,
    );
  }

  /// Upload image bytes directly (e.g. from camera capture).
  static Future<CloudinaryUploadResult> uploadImageBytes(
    Uint8List bytes,
    String filename, {
    void Function(double progress)? onProgress,
  }) async {
    final dir = Directory.systemTemp;
    final tempFile = File('${dir.path}/$filename');
    await tempFile.writeAsBytes(bytes);
    final result = await uploadImage(tempFile, onProgress: onProgress);
    try { await tempFile.delete(); } catch (_) {}
    return result;
  }

  static Future<CloudinaryUploadResult> _upload({
    required File file,
    required String resourceType,
    void Function(double progress)? onProgress,
  }) async {
    try {
      final uri = Uri.parse('$_uploadUrl/$resourceType/upload');
      final request = http.MultipartRequest('POST', uri);

      request.fields['upload_preset'] = _uploadPreset;
      request.fields['folder'] = 'arcu_auditions';

      final fileStream = http.ByteStream(file.openRead());
      final fileLength = await file.length();
      final multipartFile = http.MultipartFile(
        'file',
        fileStream,
        fileLength,
        filename: file.path.split('/').last,
      );
      request.files.add(multipartFile);

      // Send with progress tracking
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        return CloudinaryUploadResult(
          success: true,
          url: body['secure_url'] as String,
          publicId: body['public_id'] as String?,
          resourceType: resourceType,
        );
      } else {
        String errMsg = 'Upload failed (${response.statusCode})';
        try {
          final errBody = jsonDecode(response.body);
          errMsg = errBody['error']?['message'] ?? errMsg;
        } catch (_) {}
        return CloudinaryUploadResult(success: false, error: errMsg);
      }
    } catch (e) {
      return CloudinaryUploadResult(success: false, error: 'Network error: $e');
    }
  }
}

class CloudinaryUploadResult {
  final bool success;
  final String? url;
  final String? publicId;
  final String? resourceType;
  final String? error;

  CloudinaryUploadResult({
    required this.success,
    this.url,
    this.publicId,
    this.resourceType,
    this.error,
  });
}
