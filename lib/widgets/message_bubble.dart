import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../cores/models/message_model.dart';
import '../utils/theme.dart';

class MessageBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMe;

  const MessageBubble({super.key, required this.message, required this.isMe});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final locked = message.isCapsule && !message.canReveal();

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 10),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
        decoration: BoxDecoration(
          gradient: isMe ? AppGradients.sentBubble : null,
          color: isMe
              ? null
              : (isDark ? AppColors.receivedBubbleDark : AppColors.receivedBubbleLight),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(isMe ? 14 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 14),
          ),
        ),
        child: locked ? _buildLockedContent(context) : _buildNormalContent(context),
      ),
    );
  }

  Widget _buildLockedContent(BuildContext context) {
    final remaining = message.timeUntilUnlock();
    final days = remaining.inDays;
    final hours = remaining.inHours % 24;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.lock_clock, size: 18, color: AppColors.emberAmber),
            const SizedBox(width: 6),
            Text(
              message.capsuleTitle.isEmpty ? 'Time capsule' : message.capsuleTitle,
              style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          days > 0 ? 'Unlocks in $days day(s) $hours hr' : 'Unlocks in $hours hr',
          style: const TextStyle(fontSize: 12, color: Colors.white70),
        ),
      ],
    );
  }

  Widget _buildNormalContent(BuildContext context) {
    final textColor = isMe ? Colors.white : (Theme.of(context).brightness == Brightness.dark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimaryLight);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (message.isCapsule)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                Icon(Icons.lock_open, size: 14, color: textColor.withOpacity(0.8)),
                const SizedBox(width: 4),
                Text('Unlocked capsule', style: TextStyle(fontSize: 11, color: textColor.withOpacity(0.8))),
              ],
            ),
          ),
        Text(message.text, style: TextStyle(color: textColor, fontSize: 14)),
        const SizedBox(height: 4),
        Text(
          DateFormat('h:mm a').format(message.timestamp),
          style: TextStyle(fontSize: 10, color: textColor.withOpacity(0.6)),
        ),
      ],
    );
  }
}
