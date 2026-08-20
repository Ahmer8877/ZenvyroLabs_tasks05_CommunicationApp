import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../cores/models/message_model.dart';
import '../cores/services/chat_service.dart';
import '../cores/services/supabase_service.dart';
import '../utils/theme.dart';
import 'voice_message_player.dart';
import 'video_message_player.dart';
import 'file_message_card.dart';

class MessageBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMe;

  const MessageBubble({super.key, required this.message, required this.isMe});

  void _showDeleteMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return SafeArea(
          child: Container(
            margin: const EdgeInsets.all(12),
            child: Material(
              color: isDark ? AppColors.darkSurface : Colors.white,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(Icons.delete_outline),
                    title: const Text('Delete for me'),
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      final userId = SupabaseService.currentUserId;
                      if (userId != null) {
                        await ChatService().deleteForMe(message.id, userId);
                      }
                    },
                  ),
                  if (isMe)
                    ListTile(
                      leading: const Icon(Icons.delete_forever, color: Colors.red),
                      title: const Text('Delete for everyone', style: TextStyle(color: Colors.red)),
                      onTap: () async {
                        Navigator.pop(sheetContext);
                        await ChatService().deleteForEveryone(message.id);
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final locked = message.isCapsule && !message.canReveal();

    final isImageOrVideo = message.type == MessageType.image || message.type == MessageType.video;
    final showTightPadding = isImageOrVideo && !locked && !message.isDeleted;

    return GestureDetector(
      onLongPress: message.isDeleted ? null : () => _showDeleteMenu(context),
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 10),
          padding: showTightPadding ? const EdgeInsets.all(4) : const EdgeInsets.all(12),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
          decoration: BoxDecoration(
            gradient: (isMe && !message.isDeleted) ? AppGradients.sentBubble : null,
            color: message.isDeleted
                ? (isDark ? AppColors.darkSurface : Colors.grey.shade200)
                : (isMe ? null : (isDark ? AppColors.receivedBubbleDark : AppColors.receivedBubbleLight)),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(14),
              topRight: const Radius.circular(14),
              bottomLeft: Radius.circular(isMe ? 14 : 4),
              bottomRight: Radius.circular(isMe ? 4 : 14),
            ),
          ),
          child: message.isDeleted
              ? _buildDeletedContent(context)
              : (locked ? _buildLockedContent(context) : _buildNormalContent(context)),
        ),
      ),
    );
  }

  Widget _buildDeletedContent(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.block, size: 15, color: color),
        const SizedBox(width: 6),
        Text('This message was deleted', style: TextStyle(color: color, fontStyle: FontStyle.italic, fontSize: 13)),
      ],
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
        if (message.type == MessageType.voice)
          VoiceMessagePlayer(audioUrl: message.mediaUrl, isMe: isMe)
        else if (message.type == MessageType.image)
          _buildImageContent(context)
        else if (message.type == MessageType.video)
            VideoMessageThumb(videoUrl: message.mediaUrl)
          else if (message.type == MessageType.file)
              FileMessageCard(fileName: message.text, fileUrl: message.mediaUrl, isMe: isMe)
            else
              Text(message.text, style: TextStyle(color: textColor, fontSize: 14)),
        Padding(
          padding: (message.type == MessageType.image || message.type == MessageType.video)
              ? const EdgeInsets.only(top: 4, left: 6, right: 6, bottom: 2)
              : const EdgeInsets.only(top: 4),
          child: Text(
            DateFormat('h:mm a').format(message.timestamp),
            style: TextStyle(
              fontSize: 10,
              color: (message.type == MessageType.image || message.type == MessageType.video)
                  ? textColor.withOpacity(0.7)
                  : textColor.withOpacity(0.6),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildImageContent(BuildContext context) {
    if (message.mediaUrl.isEmpty) {
      return Container(
        width: 200,
        height: 150,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.black12,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.broken_image_outlined, color: Colors.grey),
      );
    }

    return GestureDetector(
      onTap: () => _openFullscreenImage(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.network(
          message.mediaUrl,
          width: 220,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return Container(
              width: 220,
              height: 220,
              alignment: Alignment.center,
              color: Colors.black12,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                value: progress.expectedTotalBytes != null
                    ? progress.cumulativeBytesLoaded / progress.expectedTotalBytes!
                    : null,
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) => Container(
            width: 220,
            height: 150,
            alignment: Alignment.center,
            color: Colors.black12,
            child: const Icon(Icons.broken_image_outlined, color: Colors.grey),
          ),
        ),
      ),
    );
  }

  void _openFullscreenImage(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(backgroundColor: Colors.black, iconTheme: const IconThemeData(color: Colors.white)),
          body: Center(
            child: InteractiveViewer(
              child: Image.network(message.mediaUrl),
            ),
          ),
        ),
      ),
    );
  }
}
