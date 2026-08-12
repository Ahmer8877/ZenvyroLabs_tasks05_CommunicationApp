import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import '../../cores/models/message_model.dart';
import '../../cores/models/user_model.dart';
import '../../cores/providers/auth_provider.dart';
import '../../cores/providers/chat_provider.dart';
import '../../cores/services/storage_service.dart';
import '../../cores/services/supabase_service.dart';
import '../../utils/constants.dart';
import '../../widgets/message_bubble.dart';
import '../../widgets/date_separator.dart';
import '../../utils/theme.dart';
import '../capsule/create_capsule_screen.dart';

class ChatScreen extends StatefulWidget {
  final String chatId;
  final String otherUserId;

  const ChatScreen({super.key, required this.chatId, required this.otherUserId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _textController = TextEditingController();
  final _storageService = StorageService();
  final _uuid = const Uuid();
  bool _sending = false;

  UserModel? _otherUser;

  @override
  void initState() {
    super.initState();
    _loadOtherUser();
  }

  Future<void> _loadOtherUser() async {
    if (widget.otherUserId.isEmpty) return;
    try {
      final data = await SupabaseService.client
          .from(SupabaseTables.profiles)
          .select()
          .eq('id', widget.otherUserId)
          .single();
      if (mounted) setState(() => _otherUser = UserModel.fromMap(data));
    } catch (_) {
      // Profile could not be loaded (e.g. deleted user) - AppBar falls back to a default title.
    }
  }

  Future<void> _sendText() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    final message = MessageModel(
      id: _uuid.v4(),
      chatId: widget.chatId,
      senderId: user.id,
      senderName: user.name,
      text: text,
    );
    _textController.clear();
    await context.read<ChatProvider>().sendMessage(message);
  }

  Future<void> _sendImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    setState(() => _sending = true);
    try {
      final url = await _storageService.uploadChatMedia(File(picked.path), widget.chatId);
      final message = MessageModel(
        id: _uuid.v4(),
        chatId: widget.chatId,
        senderId: user.id,
        senderName: user.name,
        type: MessageType.image,
        mediaUrl: url,
      );
      await context.read<ChatProvider>().sendMessage(message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _openCapsuleCreator() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CreateCapsuleScreen(chatId: widget.chatId)),
    );
  }

  /// Takes messages in chronological order (oldest -> newest) and returns a
  /// widget list in the same order with a [DateSeparator] inserted before
  /// the first message of each calendar day - same pattern WhatsApp uses.
  List<Widget> _buildDateGroupedItems(List<MessageModel> messages, String myId) {
    final items = <Widget>[];
    DateTime? lastDay;

    for (final msg in messages) {
      final msgDay = DateTime(msg.timestamp.year, msg.timestamp.month, msg.timestamp.day);
      if (lastDay == null || msgDay != lastDay) {
        items.add(DateSeparator(date: msg.timestamp));
        lastDay = msgDay;
      }
      items.add(MessageBubble(message: msg, isMe: msg.senderId == myId));
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final myId = context.read<AuthProvider>().currentUser?.id ?? '';

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: Colors.white24,
              backgroundImage: _otherUser?.photoUrl.isNotEmpty == true
                  ? NetworkImage(_otherUser!.photoUrl)
                  : null,
              child: _otherUser?.photoUrl.isEmpty != false
                  ? Text(
                _otherUser?.name.isNotEmpty == true ? _otherUser!.name[0].toUpperCase() : '?',
                style: const TextStyle(color: Colors.white, fontSize: 14),
              )
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _otherUser?.name ?? 'Chat',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (_otherUser != null)
                    Text(
                      _otherUser!.status == 'online' ? 'Online' : 'Offline',
                      style: const TextStyle(fontSize: 11, color: Colors.white70),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<MessageModel>>(
              stream: context.read<ChatProvider>().messagesStream(widget.chatId),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final messages = snapshot.data!; // oldest -> newest
                final items = _buildDateGroupedItems(messages, myId); // oldest -> newest, with separators
                final reversedItems = items.reversed.toList(); // for reverse:true ListView

                return ListView.builder(
                  reverse: true,
                  itemCount: reversedItems.length,
                  itemBuilder: (context, i) => reversedItems[i],
                );
              },
            ),
          ),
          if (_sending) const LinearProgressIndicator(minHeight: 2),
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.lock_clock, color: AppColors.emberAmber),
              tooltip: 'Send a time capsule',
              onPressed: _openCapsuleCreator,
            ),
            IconButton(icon: const Icon(Icons.image_outlined), onPressed: _sendImage),
            Expanded(
              child: TextField(
                controller: _textController,
                decoration: InputDecoration(
                  hintText: 'Message',
                  filled: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.send, color: AppColors.twilightViolet),
              onPressed: _sendText,
            ),
          ],
        ),
      ),
    );
  }
}
