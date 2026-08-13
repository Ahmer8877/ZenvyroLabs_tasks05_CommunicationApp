import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../utils/constants.dart';
import 'supabase_service.dart';

class StorageService {
  final _client = SupabaseService.client;
  final _uuid = const Uuid();

  /// Uploads a chat media file (image/video/document) and returns its public URL.
  Future<String> uploadChatMedia(File file, String chatId) async {
    final ext = file.path.split('.').last;
    final fileName = '$chatId/${_uuid.v4()}.$ext';

    await _client.storage.from(StorageBuckets.chatMedia).upload(fileName, file);

    return _client.storage.from(StorageBuckets.chatMedia).getPublicUrl(fileName);
  }
    ///upload avatar
  Future<String> uploadAvatar(File file, String userId) async {
    final ext = file.path.split('.').last;
    final fileName = '$userId/avatar.$ext';

    await _client.storage.from(StorageBuckets.avatars).upload(
          fileName,
          file,
          fileOptions: const FileOptions(upsert: true),
        );

    return _client.storage.from(StorageBuckets.avatars).getPublicUrl(fileName);
  }
}
