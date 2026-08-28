import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../cores/models/chat_model.dart';
import '../../cores/models/user_model.dart';
import '../../cores/providers/auth_provider.dart';
import '../../cores/providers/chat_provider.dart';
import '../../cores/providers/connection_provider.dart';
import '../../cores/services/connection_service.dart';
import '../../cores/services/supabase_service.dart';
import '../../utils/constants.dart';
import '../../utils/theme.dart';
import '../../widgets/chat_tile.dart';
import '../../widgets/status_strip.dart';
import '../chat/chat_screen.dart';
import '../chat/new_chat_screen.dart';
import '../connections/connection_requests_screen.dart';

class ChatsTab extends StatefulWidget {
  const ChatsTab({super.key});

  @override
  State<ChatsTab> createState() => _ChatsTabState();
}

class _ChatsTabState extends State<ChatsTab> {
  @override
  void initState() {
    super.initState();
    context.read<ChatProvider>().listenToChats();
    context.read<ConnectionProvider>().listenForMyRequestUpdates();
  }

  @override
  Widget build(BuildContext context) {
    final chatProvider = context.watch<ChatProvider>();
    final myId = context.read<AuthProvider>().currentUser?.id ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chronicle'),
        actions: [
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: ConnectionService().streamIncomingRequests(),
            builder: (context, snapshot) {
              final count = snapshot.data?.length ?? 0;
              return IconButton(
                icon: Badge(
                  isLabelVisible: count > 0,
                  label: Text('$count'),
                  child: const Icon(Icons.person_add_alt_1_outlined),
                ),
                tooltip: 'Connection requests',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ConnectionRequestsScreen()),
                ),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.emberAmber,
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NewChatScreen())),
        child: const Icon(Icons.chat, color: Colors.white),
      ),
      body: Column(
        children: [
          const StatusStrip(),
          const Divider(height: 1),
          Expanded(
            child: chatProvider.chats.isEmpty
                ? const Center(child: Text('No chats yet. Tap + to start one.'))
                : ListView.builder(
              itemCount: chatProvider.chats.length,
              itemBuilder: (context, i) {
                final chat = chatProvider.chats[i];
                return _ChatListEntry(chat: chat, myId: myId);
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Resolves and displays the other participant's name/avatar for a 1:1 chat.
/// This is needed because ChatModel from the chats stream doesn't carry
/// participant ids - they live in a separate chat_participants table.
class _ChatListEntry extends StatefulWidget {
  final ChatModel chat;
  final String myId;

  const _ChatListEntry({required this.chat, required this.myId});

  @override
  State<_ChatListEntry> createState() => _ChatListEntryState();
}

class _ChatListEntryState extends State<_ChatListEntry> {
  String _otherId = '';
  UserModel? _otherUser;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _resolveOtherUser();
  }

  Future<void> _resolveOtherUser() async {
    if (widget.chat.isGroup) {
      if (mounted) setState(() => _loaded = true);
      return;
    }
    try {
      final rows = await SupabaseService.client
          .from(SupabaseTables.chatParticipants)
          .select('user_id')
          .eq('chat_id', widget.chat.id);

      final otherId = (rows as List)
          .map((r) => r['user_id'].toString())
          .firstWhere((id) => id != widget.myId, orElse: () => '');

      if (otherId.isNotEmpty) {
        final profileData =
        await SupabaseService.client.from(SupabaseTables.profiles).select().eq('id', otherId).single();
        if (mounted) {
          setState(() {
            _otherId = otherId;
            _otherUser = UserModel.fromMap(profileData);
            _loaded = true;
          });
        }
        return;
      }
    } catch (_) {
      // Fall through to loaded=true with no resolved user (e.g. deleted profile).
    }
    if (mounted) setState(() => _loaded = true);
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.chat.isGroup
        ? widget.chat.groupName
        : (_otherUser?.name ?? (_loaded ? 'Unknown user' : 'Loading...'));

    return ChatTile(
      chat: widget.chat,
      title: title,
      avatarUrl: widget.chat.isGroup ? widget.chat.groupPhotoUrl : _otherUser?.photoUrl,
      onTap: _loaded
          ? () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(chatId: widget.chat.id, otherUserId: _otherId),
        ),
      )
          : null,
    );
  }
}
