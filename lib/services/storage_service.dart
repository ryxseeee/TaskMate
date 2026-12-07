import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../firebase_options.dart';
import '../models/attachment_model.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  static const int maxFileSizeBytes = 15 * 1024 * 1024; // 15MB

  /// Pick one or more files from device
  Future<List<PlatformFile>> pickFiles({bool allowMultiple = true}) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: allowMultiple,
        type: FileType.custom,
        allowedExtensions: [
          'jpg', 'jpeg', 'png', 'pdf', 'doc', 'docx', 'txt', 'ppt', 'pptx'
        ],
      );

      if (result == null || result.files.isEmpty) {
        return [];
      }

      // Check size restrictions
      for (final file in result.files) {
        if (file.size > maxFileSizeBytes) {
          throw Exception(
              'File "${file.name}" exceeds the 15MB limit (${(file.size / (1024 * 1024)).toStringAsFixed(1)}MB).');
        }
      }

      return result.files;
    } catch (e) {
      debugPrint('File picking error: $e');
      rethrow;
    }
  }

  /// Upload a local file to Firebase Cloud Storage under users/{userId}/tasks/{taskId}/{fileName}
  Future<TaskAttachment> uploadTaskAttachment({
    required String userId,
    required String taskId,
    required PlatformFile file,
  }) async {
    final fileId = const Uuid().v4();

    // If Firebase Storage is not configured, preserve local file path
    if (!DefaultFirebaseOptions.isConfigured) {
      return TaskAttachment(
        id: fileId,
        name: file.name,
        url: file.path ?? '',
        storagePath: file.path ?? '',
        size: file.size,
        mimeType: _inferMimeType(file.extension ?? ''),
        uploadedAt: DateTime.now(),
      );
    }

    try {
      final sanitizedName = file.name.replaceAll(RegExp(r'[^\w\.\-]'), '_');
      final storagePath = 'users/$userId/tasks/$taskId/${fileId}_$sanitizedName';

      final storageRef = _storage.ref().child(storagePath);
      final metadata = SettableMetadata(
        contentType: _inferMimeType(file.extension ?? ''),
        customMetadata: {
          'originalName': file.name,
          'uploadedBy': userId,
          'taskId': taskId,
        },
      );

      UploadTask uploadTask;
      if (kIsWeb) {
        if (file.bytes == null) {
          throw Exception('File bytes are missing.');
        }
        uploadTask = storageRef.putData(file.bytes!, metadata);
      } else {
        if (file.path == null) {
          throw Exception('File path is missing.');
        }
        uploadTask = storageRef.putFile(File(file.path!), metadata);
      }

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      return TaskAttachment(
        id: fileId,
        name: file.name,
        url: downloadUrl,
        storagePath: storagePath,
        size: file.size,
        mimeType: metadata.contentType ?? 'application/octet-stream',
        uploadedAt: DateTime.now(),
      );
    } catch (e) {
      debugPrint('Cloud storage upload notice: $e');
      // Graceful fallback to local file reference
      return TaskAttachment(
        id: fileId,
        name: file.name,
        url: file.path ?? '',
        storagePath: file.path ?? '',
        size: file.size,
        mimeType: _inferMimeType(file.extension ?? ''),
        uploadedAt: DateTime.now(),
      );
    }
  }

  /// Delete attachment from Firebase Storage
  Future<void> deleteAttachment(String storagePath) async {
    if (!DefaultFirebaseOptions.isConfigured || storagePath.isEmpty) return;
    try {
      if (storagePath.startsWith('users/')) {
        final ref = _storage.ref().child(storagePath);
        await ref.delete();
      }
    } catch (e) {
      debugPrint('Notice deleting file from storage: $e');
    }
  }

  /// Download and open attachment locally
  Future<void> openAttachment(TaskAttachment attachment) async {
    try {
      // 1. If attachment URL is a local file path
      if (!attachment.url.startsWith('http') && attachment.url.isNotEmpty) {
        final localFile = File(attachment.url);
        if (await localFile.exists()) {
          final result = await OpenFilex.open(localFile.path);
          if (result.type != ResultType.done) {
            throw Exception(result.message);
          }
          return;
        }
      }

      // 2. If it is a remote Cloud Storage URL
      final tempDir = await getTemporaryDirectory();
      final localFile = File('${tempDir.path}/${attachment.id}_${attachment.name}');

      if (!await localFile.exists()) {
        final response = await http.get(Uri.parse(attachment.url));
        if (response.statusCode == 200) {
          await localFile.writeAsBytes(response.bodyBytes);
        } else {
          throw Exception('Failed to download attachment from server.');
        }
      }

      final result = await OpenFilex.open(localFile.path);
      if (result.type != ResultType.done) {
        throw Exception(result.message);
      }
    } catch (e) {
      debugPrint('Error opening file: $e');
      throw Exception('Could not open file: ${e.toString()}');
    }
  }

  String _inferMimeType(String extension) {
    switch (extension.toLowerCase()) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'pdf':
        return 'application/pdf';
      case 'doc':
        return 'application/msword';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'ppt':
        return 'application/vnd.ms-powerpoint';
      case 'pptx':
        return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
      case 'txt':
        return 'text/plain';
      default:
        return 'application/octet-stream';
    }
  }
}
