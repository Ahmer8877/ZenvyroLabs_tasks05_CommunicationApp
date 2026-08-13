import 'package:flutter/foundation.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../services/chat_service.dart';

class ChatProvider extends ChangeNotifier {
  final ChatService _chatService = ChatService();

  List<ChatModel> _chats = [];
  List<ChatModel> get chats => _chats;

  ///listen to chats
  void listenToChats() {
    _chatService.streamMyChats().listen((chats) {
      _chats = chats;
      notifyListeners();
    });
  }

  Stream<List<MessageModel>> messagesStream(String chatId) {
    return _chatService.streamMessages(chatId);
  }

  Future<String> openChatWith(String otherUserId) {
    return _chatService.getOrCreateOneToOneChat(otherUserId);
  }

  Future<void> sendMessage(MessageModel message) {
    return _chatService.sendMessage(message);
  }
}
