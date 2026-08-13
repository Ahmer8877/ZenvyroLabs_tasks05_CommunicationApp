import 'package:flutter/material.dart';
import '../../cores/models/message_model.dart';
import '../../cores/services/capsule_service.dart';
import '../../cores/services/supabase_service.dart';
import '../../utils/constants.dart';
import '../../widgets/capsule_card.dart';
import '../chat/chat_screen.dart';

class CapsulesTab extends StatefulWidget {
  const CapsulesTab({super.key});

  @override
  State<CapsulesTab> createState() => _CapsulesTabState();
}

class _CapsulesTabState extends State<CapsulesTab> {
  final _capsuleService = CapsuleService();
  bool _opening = false;

  /// Finds the other participant of the capsule's chat, then opens that
  /// chat screen so the capsule is viewed in its real conversation context.
  Future<void> _openCapsule(MessageModel capsule) async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      final myId = SupabaseService.currentUserId ?? '';
      final rows = await SupabaseService.client
          .from(SupabaseTables.chatParticipants)
          .select('user_id')
          .eq('chat_id', capsule.chatId);

      final otherId = (rows as List)
          .map((r) => r['user_id'].toString())
          .firstWhere((id) => id != myId, orElse: () => '');

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(chatId: capsule.chatId, otherUserId: otherId),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open chat: $e')),
      );
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ///main root of screen
    return Scaffold(
      ///app bar
      appBar: AppBar(title: const Text('Time capsules')),
      ///body of screen
      body: Stack(
        children: [
          StreamBuilder<List<MessageModel>>(
            stream: _capsuleService.streamMyCapsules(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final capsules = snapshot.data!;
              if (capsules.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No time capsules yet.\nOpen a chat and tap the clock icon to send one.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }
              return ListView.builder(
                itemCount: capsules.length,
                itemBuilder: (context, i) => CapsuleCard(
                  capsule: capsules[i],
                  onTap: () => _openCapsule(capsules[i]),
                ),
              );
            },
          ),
          if (_opening)
            Container(
              color: Colors.black.withOpacity(0.1),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
