import 'package:flutter/material.dart';
import '../../cores/models/user_model.dart';
import '../../cores/services/chat_service.dart';
import '../../cores/services/connection_service.dart';
import '../../cores/services/supabase_service.dart';
import '../../utils/constants.dart';
import '../../utils/theme.dart';
import '../chat/chat_screen.dart';

class ConnectionRequestsScreen extends StatefulWidget {
  const ConnectionRequestsScreen({super.key});

  @override
  State<ConnectionRequestsScreen> createState() => _ConnectionRequestsScreenState();
}

class _ConnectionRequestsScreenState extends State<ConnectionRequestsScreen> {
  final _connectionService = ConnectionService();
  final _chatService = ChatService();
  bool _processing = false;

  Future<UserModel?> _getProfile(String userId) async {
    try {
      final data = await SupabaseService.client.from(SupabaseTables.profiles).select().eq('id', userId).single();
      return UserModel.fromMap(data);
    } catch (_) {
      return null;
    }
  }

  Future<void> _accept(String requestId, String senderId) async {
    setState(() => _processing = true);
    try {
      await _connectionService.acceptRequest(requestId);
      final chatId = await _chatService.getOrCreateOneToOneChat(senderId);
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ChatScreen(chatId: chatId, otherUserId: senderId)),
      );
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _decline(String requestId) async {
    setState(() => _processing = true);
    try {
      await _connectionService.declineRequest(requestId);
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Connection requests')),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _connectionService.streamIncomingRequests(),
        builder: (context, snapshot) {
          final requests = snapshot.data ?? [];
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          if (requests.isEmpty) {
            return const Center(child: Text('No pending requests'));
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: requests.length,
            itemBuilder: (context, i) {
              final req = requests[i];
              final senderId = req['sender_id'].toString();
              final requestId = req['id'].toString();

              return FutureBuilder<UserModel?>(
                future: _getProfile(senderId),
                builder: (context, userSnap) {
                  final user = userSnap.data;
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      leading: CircleAvatar(
                        radius: 22,
                        backgroundColor: AppColors.twilightViolet.withOpacity(0.15),
                        backgroundImage:
                            (user?.photoUrl.isNotEmpty ?? false) ? NetworkImage(user!.photoUrl) : null,
                        child: (user == null || user.photoUrl.isEmpty)
                            ? Text(
                                user != null && user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                                style: const TextStyle(color: AppColors.twilightViolet, fontWeight: FontWeight.bold),
                              )
                            : null,
                      ),
                      title: Text(user?.name ?? 'Loading...', style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: const Text('wants to connect with you'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.red),
                            onPressed: _processing ? null : () => _decline(requestId),
                          ),
                          IconButton(
                            icon: const Icon(Icons.check_circle, color: Colors.green),
                            onPressed: _processing ? null : () => _accept(requestId, senderId),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
