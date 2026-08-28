import 'dart:async';
import 'dart:io';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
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
import '../call/outgoing_call_screen.dart';
import '../capsule/create_capsule_screen.dart';

class ChatScreen extends StatefulWidget {
  final String chatId;
  final String otherUserId;

  const ChatScreen({super.key, required this.chatId, required this.otherUserId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  ///controllers and services and variable
  final _textController = TextEditingController();
  final _storageService = StorageService();
  final _uuid = const Uuid();
  bool _sending = false;

  UserModel? _otherUser;

  ///Voice note recording state
  final _audioRecorder = AudioRecorder();
  bool _isRecording = false;
  Duration _recordElapsed = Duration.zero;
  Timer? _recordTimer;

  @override
  void initState() {
    super.initState();
    _loadOtherUser();
  }
      ///load other user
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
    ///send text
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
    ///send image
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
    ///send video
  Future<void> _sendVideo() async {
    final picked = await ImagePicker().pickVideo(source: ImageSource.gallery);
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
        type: MessageType.video,
        mediaUrl: url,
      );
      await context.read<ChatProvider>().sendMessage(message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendFile() async {
    final picked = await openFile(); // file_selector - lets the user pick any file type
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
        type: MessageType.file,
        text: picked.name, // the filename is stored in `text` for file-type messages
        mediaUrl: url,
      );
      await context.read<ChatProvider>().sendMessage(message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  ///show attachment sheet
  void _showAttachmentSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        child: Container(
          margin: const EdgeInsets.all(12),
          child: Material(
            color: Theme.of(context).brightness == Brightness.dark ? AppColors.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.twilightViolet,
                      child: Icon(Icons.image, color: Colors.white),
                    ),
                    title: const Text('Photo'),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _sendImage();
                    },
                  ),
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.duskyRose,
                      child: Icon(Icons.videocam, color: Colors.white),
                    ),
                    title: const Text('Video'),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _sendVideo();
                    },
                  ),
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.emberAmber,
                      child: Icon(Icons.insert_drive_file, color: Colors.white),
                    ),
                    title: const Text('Document'),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _sendFile();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
    ///open capsule creator
  void _openCapsuleCreator() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CreateCapsuleScreen(chatId: widget.chatId)),
    );
  }

  ///Voice note recording
  ///
  Future<void> _startRecording() async {
    final hasPermission = await _audioRecorder.hasPermission();
    if (!hasPermission) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Microphone permission is required to record a voice note')),
        );
      }
      return;
    }

    final path = '${Directory.systemTemp.path}/${_uuid.v4()}.m4a';
    await _audioRecorder.start(const RecordConfig(), path: path);

    setState(() {
      _isRecording = true;
      _recordElapsed = Duration.zero;
    });

    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _recordElapsed += const Duration(seconds: 1));
    });
  }
    ///Voice note recording(cancel)
  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    final path = await _audioRecorder.stop();
    if (path != null) {
      final file = File(path);
      if (await file.exists()) await file.delete();
    }
    if (mounted) setState(() => _isRecording = false);
  }
    ///stop and send voice note
  Future<void> _stopRecordingAndSend() async {
    _recordTimer?.cancel();
    final path = await _audioRecorder.stop();
    if (mounted) setState(() => _isRecording = false);
    if (path == null) return;

    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    setState(() => _sending = true);
    try {
      final url = await _storageService.uploadChatMedia(File(path), widget.chatId);
      final message = MessageModel(
        id: _uuid.v4(),
        chatId: widget.chatId,
        senderId: user.id,
        senderName: user.name,
        type: MessageType.voice,
        mediaUrl: url,
      );
      await context.read<ChatProvider>().sendMessage(message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String _formatElapsed(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(1, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _audioRecorder.dispose();
    _textController.dispose();
    super.dispose();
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
    ///auth provider
    final myId = context.read<AuthProvider>().currentUser?.id ?? '';

    ///main root of screen
    return Scaffold(
      ///app bar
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
        actions: [
          IconButton(
            icon: const Icon(Icons.call),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => OutgoingCallScreen(
                    receiverId: widget.otherUserId,
                    receiverName: _otherUser?.name ?? 'User',
                    receiverPhotoUrl: _otherUser?.photoUrl ?? '',
                  ),
                ),
              );
            },
          ),
        ],
      ),
      ///body of screen
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<MessageModel>>(
              stream: context.read<ChatProvider>().messagesStream(widget.chatId),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final messages = snapshot.data!
                    .where((m) => !m.isDeletedForMe(myId))
                    .toList(); // oldest -> newest, excluding messages I deleted "for me"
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
    if (_isRecording) return _buildRecordingBar();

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
            IconButton(icon: const Icon(Icons.attach_file), onPressed: _showAttachmentSheet),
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
            // Mic button when the text field is empty, send button once typing starts.
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _textController,
              builder: (context, value, _) {
                if (value.text.trim().isEmpty) {
                  return IconButton(
                    icon: const Icon(Icons.mic, color: AppColors.twilightViolet),
                    tooltip: 'Record a voice note',
                    onPressed: _startRecording,
                  );
                }
                return IconButton(
                  icon: const Icon(Icons.send, color: AppColors.twilightViolet),
                  onPressed: _sendText,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordingBar() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              tooltip: 'Cancel recording',
              onPressed: _cancelRecording,
            ),
            const SizedBox(width: 4),
            _PulsingDot(),
            const SizedBox(width: 10),
            Text(
              _formatElapsed(_recordElapsed),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('Recording voice note...', style: TextStyle(color: Colors.grey)),
            ),
            IconButton(
              icon: const Icon(Icons.send, color: AppColors.twilightViolet),
              tooltip: 'Send voice note',
              onPressed: _stopRecordingAndSend,
            ),
          ],
        ),
      ),
    );
  }
}

/// A small pulsing red dot shown while recording, mirroring WhatsApp's
/// recording indicator.
class _PulsingDot extends StatefulWidget {
  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
  AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.3, end: 1.0).animate(_controller),
      child: const CircleAvatar(radius: 5, backgroundColor: Colors.red),
    );
  }
}
