import 'dart:async';

import 'package:flutter/foundation.dart';
import '../../utils/constants.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../services/chat_service.dart';
import '../services/notification_service.dart';
import '../services/supabase_service.dart';

class ChatProvider extends ChangeNotifier {
  final ChatService _chatService = ChatService();
  StreamSubscription<List<ChatModel>>? _chatsSubscription;

  List<ChatModel> _chats = [];
  List<ChatModel> get chats => _chats;

  // Tracks the last message time we've already seen per chat, so we only
  // notify for genuinely NEW messages - not every time the stream re-emits
  // the current state (which happens on every change to any chat's row).
  final Map<String, DateTime> _lastSeenMessageTime = {};
  bool _isFirstEmission = true;

  Future<void> listenToChats() async {
    final sessionValid = await SupabaseService.ensureValidSession();

    if (!sessionValid) {
      debugPrint('Cannot start chat realtime: session is invalid.');
      return;
    }

    await _chatsSubscription?.cancel();

    _chatsSubscription = _chatService.streamMyChats().listen(
          (chats) {
        _checkForNewMessages(chats);

        _chats = chats;
        notifyListeners();
      },
      onError: (error) {
        debugPrint('Chat realtime error: $error');
      },
    );
  }

  ///check for new messages
  Future<void> _checkForNewMessages(List<ChatModel> chats) async {
    final myId = SupabaseService.currentUserId;

    for (final chat in chats) {
      final previous = _lastSeenMessageTime[chat.id];
      _lastSeenMessageTime[chat.id] = chat.lastMessageTime;

      // Skip the very first emission (initial load) so we don't fire a
      // notification for every existing chat when the app starts up.
      if (_isFirstEmission) continue;

      final isNewMessage = previous == null || chat.lastMessageTime.isAfter(previous);
      final isFromSomeoneElse = chat.lastMessageSenderId.isNotEmpty && chat.lastMessageSenderId != myId;

      if (isNewMessage && isFromSomeoneElse) {
        final senderName = await _fetchSenderName(chat.lastMessageSenderId);
        final preview = chat.lastMessageType == 'capsule'
            ? '🔒 Sent a time capsule'
            : chat.lastMessageType == 'image'
            ? '📷 Sent a photo'
            : chat.lastMessageType == 'video'
            ? '🎥 Sent a video'
            : chat.lastMessageType == 'voice'
            ? '🎙️ Sent a voice note'
            : chat.lastMessage;

        await NotificationService.showNewMessageNotification(
          senderName: senderName,
          message: preview,
        );
      }
    }

    _isFirstEmission = false;
  }
      ///fetch sender name
  Future<String> _fetchSenderName(String senderId) async {
    try {
      final data = await SupabaseService.client
          .from(SupabaseTables.profiles)
          .select('name')
          .eq('id', senderId)
          .single();
      return data['name'] ?? 'New message';
    } catch (_) {
      return 'New message';
    }
  }
      ///get messages
  Stream<List<MessageModel>> messagesStream(String chatId) {
    return _chatService.streamMessages(chatId);
  }
    ///open chat
  Future<String> openChatWith(String otherUserId) {
    return _chatService.getOrCreateOneToOneChat(otherUserId);
  }
    ///send message
  Future<void> sendMessage(MessageModel message) {
    return _chatService.sendMessage(message);
  }
  @override
  void dispose() {
    _chatsSubscription?.cancel();
    super.dispose();
  }
}
