import 'package:uuid/uuid.dart';
import '../../utils/constants.dart';
import 'supabase_service.dart';
import 'chat_service.dart';
import '../models/message_model.dart';

/// Handles creation and retrieval of Time Capsule messages -
/// the app's unique differentiating feature. A capsule message is a
/// normal message with `is_capsule = true` and a future `unlock_time`.
/// Actual reveal enforcement happens via a Postgres RLS policy / view
/// (see supabase/schema.sql) so a locked capsule's real content is
/// never sent to the receiver's device before unlock time.
class CapsuleService {
  final _client = SupabaseService.client;
  final _chatService = ChatService();
  final _uuid = const Uuid();

  Future<void> createCapsule({
    required String chatId,
    required String senderId,
    required String senderName,
    required String title,
    required String text,
    required DateTime unlockTime,
    String mediaUrl = '',
    MessageType type = MessageType.text,
  }) async {
    final message = MessageModel(
      id: _uuid.v4(),
      chatId: chatId,
      senderId: senderId,
      senderName: senderName,
      text: text,
      type: type,
      mediaUrl: mediaUrl,
      isCapsule: true,
      unlockTime: unlockTime,
      capsuleTitle: title,
    );

    await _chatService.sendMessage(message);
  }

  /// All capsules (locked + unlocked) visible to the current user across chats.
  Stream<List<MessageModel>> streamMyCapsules() {
    return _client
        .from(SupabaseTables.messages)
        .stream(primaryKey: ['id'])
        .eq('is_capsule', true)
        .order('unlock_time', ascending: true)
        .map((rows) => rows.map((r) => MessageModel.fromMap(r)).toList());
  }
}
