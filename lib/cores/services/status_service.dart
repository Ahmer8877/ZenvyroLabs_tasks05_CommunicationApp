import 'dart:io';
import 'package:uuid/uuid.dart';
import '../../utils/constants.dart';
import 'supabase_service.dart';
import '../models/status_model.dart';

class StatusService {
  final _client = SupabaseService.client;
  final _uuid = const Uuid();

  Future<void> createTextStatus({required String text, required String backgroundColor}) async {
    final uid = SupabaseService.currentUserId!;
    final status = StatusModel(
      id: _uuid.v4(),
      userId: uid,
      type: StatusType.text,
      textContent: text,
      backgroundColor: backgroundColor,
    );
    await _client.from('statuses').insert(status.toMap());
  }

  Future<void> createImageStatus(File file) async {
    final uid = SupabaseService.currentUserId!;
    final ext = file.path.split('.').last;
    final fileName = '$uid/${_uuid.v4()}.$ext';
    await _client.storage.from('status-media').upload(fileName, file);
    final url = _client.storage.from('status-media').getPublicUrl(fileName);

    final status = StatusModel(id: _uuid.v4(), userId: uid, type: StatusType.image, mediaUrl: url);
    await _client.from('statuses').insert(status.toMap());
  }

  Future<void> createVideoStatus(File file) async {
    final uid = SupabaseService.currentUserId!;
    final ext = file.path.split('.').last;
    final fileName = '$uid/${_uuid.v4()}.$ext';
    await _client.storage.from('status-media').upload(fileName, file);
    final url = _client.storage.from('status-media').getPublicUrl(fileName);

    final status = StatusModel(id: _uuid.v4(), userId: uid, type: StatusType.video, mediaUrl: url);
    await _client.from('statuses').insert(status.toMap());
  }

  /// All non-expired statuses from everyone, newest first. The UI groups
  /// these by user_id to build the horizontal status strip.
  Stream<List<StatusModel>> streamActiveStatuses() {
    return _client
        .from('statuses')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((rows) => rows
        .map((r) => StatusModel.fromMap(r))
        .where((s) => !s.isExpired)
        .toList());
  }

  Future<void> markViewed(String statusId) async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) return;
    try {
      await _client.from('status_views').insert({'status_id': statusId, 'viewer_id': uid});
    } catch (_) {
      // Already viewed (primary key conflict) - safe to ignore.
    }
  }

  /// Returns the list of viewers (with name/photo) for [statusId], newest first.
  Future<List<Map<String, dynamic>>> getViewers(String statusId) async {
    final views = await _client
        .from('status_views')
        .select('viewer_id, viewed_at')
        .eq('status_id', statusId)
        .order('viewed_at', ascending: false);

    final viewerIds = (views as List).map((v) => v['viewer_id'].toString()).toList();
    if (viewerIds.isEmpty) return [];

    final profiles = await _client.from(SupabaseTables.profiles).select().inFilter('id', viewerIds);
    final profileMap = {for (final p in profiles as List) p['id'].toString(): p};

    return views.map((v) {
      final profile = profileMap[v['viewer_id'].toString()];
      return {
        'name': profile?['name'] ?? 'Unknown',
        'photo_url': profile?['photo_url'] ?? '',
        'viewed_at': v['viewed_at'],
      };
    }).toList();
  }
}
