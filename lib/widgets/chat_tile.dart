import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../cores/models/chat_model.dart';
import '../utils/theme.dart';

class ChatTile extends StatelessWidget {
  final ChatModel chat;
  final String title;
  final String? avatarUrl;
  final VoidCallback? onTap;

  const ChatTile({
    super.key,
    required this.chat,
    required this.title,
    required this.onTap,
    this.avatarUrl,
  });

  @override
  Widget build(BuildContext context) {
    final isCapsule = chat.lastMessageType == 'capsule';

    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        radius: 24,
        backgroundColor: AppColors.twilightViolet.withOpacity(0.15),
        backgroundImage: avatarUrl != null && avatarUrl!.isNotEmpty ? NetworkImage(avatarUrl!) : null,
        child: avatarUrl == null || avatarUrl!.isEmpty
            ? Text(title.isNotEmpty ? title[0].toUpperCase() : '?',
                style: const TextStyle(color: AppColors.twilightViolet, fontWeight: FontWeight.bold))
            : null,
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Row(
        children: [
          if (isCapsule) const Icon(Icons.lock_clock, size: 14, color: AppColors.emberAmber),
          if (isCapsule) const SizedBox(width: 4),
          Expanded(
            child: Text(
              chat.lastMessage.isEmpty ? 'Say hello 👋' : chat.lastMessage,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      trailing: Text(
        timeago.format(chat.lastMessageTime, locale: 'en_short'),
        style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight),
      ),
    );
  }
}
