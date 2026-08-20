import 'package:uuid/uuid.dart';
import '../../utils/constants.dart';
import 'supabase_service.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';

class ChatService {
  final _client = SupabaseService.client;
  final _uuid = const Uuid();

  /// Finds an existing 1:1 chat between the current user and [otherUserId],
  /// or creates a new one if none exists.
  Future<String> getOrCreateOneToOneChat(String otherUserId) async {
    final myId = SupabaseService.currentUserId!;

    // Look for chats the current user participates in, then check
    // if the other user is also a participant of any of them.
    final myChats = await _client
        .from(SupabaseTables.chatParticipants)
        .select('chat_id')
        .eq('user_id', myId);

    final myChatIds = (myChats as List).map((e) => e['chat_id'].toString()).toList();

    if (myChatIds.isNotEmpty) {
      final shared = await _client
          .from(SupabaseTables.chatParticipants)
          .select('chat_id')
          .eq('user_id', otherUserId)
          .inFilter('chat_id', myChatIds);

      if ((shared as List).isNotEmpty) {
        return shared.first['chat_id'].toString();
      }
    }

    // Create new chat
    final chatId = _uuid.v4();
    await _client.from(SupabaseTables.chats).insert({
      'id': chatId,
      'is_group': false,
      'created_at': DateTime.now().toIso8601String(),
    });

    await _client.from(SupabaseTables.chatParticipants).insert([
      {'chat_id': chatId, 'user_id': myId},
      {'chat_id': chatId, 'user_id': otherUserId},
    ]);

    return chatId;
  }

  /// Realtime stream of all chats the current user is part of,
  /// ordered by most recent activity.
  Stream<List<ChatModel>> streamMyChats() {
    final myId = SupabaseService.currentUserId!;
    return _client
        .from(SupabaseTables.chats)
        .stream(primaryKey: ['id'])
        .order('last_message_time', ascending: false)
        .map((rows) => rows.map((r) => ChatModel.fromMap(r)).toList())
        .asyncMap((chats) async {
      // Filter to chats where current user is a participant
      final participantRows = await _client
          .from(SupabaseTables.chatParticipants)
          .select('chat_id')
          .eq('user_id', myId);
      final myChatIds = (participantRows as List).map((e) => e['chat_id'].toString()).toSet();
      return chats.where((c) => myChatIds.contains(c.id)).toList();
    });
  }

  /// Realtime stream of messages for a given chat, oldest first.
  Stream<List<MessageModel>> streamMessages(String chatId) {
    return _client
        .from(SupabaseTables.messages)
        .stream(primaryKey: ['id'])
        .eq('chat_id', chatId)
        .order('timestamp', ascending: true)
        .map((rows) => rows.map((r) => MessageModel.fromMap(r)).toList());
  }
    ///send msg service
  Future<void> sendMessage(MessageModel message) async {
    await _client.from(SupabaseTables.messages).insert(message.toMap());

    await _client.from(SupabaseTables.chats).update({
      'last_message': message.isCapsule ? '🔒 Time capsule' : message.text,
      'last_message_type': message.type.name,
      'last_message_time': message.timestamp.toIso8601String(),
      'last_message_sender_id': message.senderId,
    }).eq('id', message.chatId);
  }
    ///mark as read service
  Future<void> markAsRead(String messageId, String userId) async {
    final data = await _client
        .from(SupabaseTables.messages)
        .select('read_by')
        .eq('id', messageId)
        .single();
    final readBy = List<String>.from(data['read_by'] ?? []);
    if (!readBy.contains(userId)) {
      readBy.add(userId);
      await _client.from(SupabaseTables.messages).update({'read_by': readBy}).eq('id', messageId);
    }
  }

  /// Hides this message only for [userId] - other participants still see
  /// it normally. Adds their id to the message's deleted_for array.
  Future<void> deleteForMe(String messageId, String userId) async {
    final data = await _client
        .from(SupabaseTables.messages)
        .select('deleted_for')
        .eq('id', messageId)
        .single();
    final deletedFor = List<String>.from(data['deleted_for'] ?? []);
    if (!deletedFor.contains(userId)) {
      deletedFor.add(userId);
      await _client.from(SupabaseTables.messages).update({'deleted_for': deletedFor}).eq('id', messageId);
    }
  }

  /// Clears the message content for everyone in the chat - all
  /// participants will see a "This message was deleted" placeholder.
  /// Only the original sender should be allowed to do this (enforced by
  /// only showing the option to them in the UI).
  Future<void> deleteForEveryone(String messageId) async {
    await _client.from(SupabaseTables.messages).update({
      'is_deleted': true,
      'text': '',
      'media_url': '',
    }).eq('id', messageId);
  }
}
