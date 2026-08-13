enum MessageType { text, image, video, file, voice, capsule }

class MessageModel {
  final String id;
  final String chatId;
  final String senderId;
  final String senderName;
  final String text;
  final MessageType type;
  final String mediaUrl;
  final DateTime timestamp;
  final List<String> readBy;

  // --- Time Capsule specific fields (unique feature) ---
  final bool isCapsule;
  final DateTime? unlockTime; // message hidden until this time
  final String capsuleTitle; // e.g. "Happy Birthday 2027!"

  MessageModel({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.senderName,
    this.text = '',
    this.type = MessageType.text,
    this.mediaUrl = '',
    DateTime? timestamp,
    this.readBy = const [],
    this.isCapsule = false,
    this.unlockTime,
    this.capsuleTitle = '',
  }) : timestamp = timestamp ?? DateTime.now();

  /// Whether the current viewer is allowed to see the real content.
  /// This is a client-side convenience check — the real enforcement
  /// happens via a Postgres Row Level Security policy (see README).
  bool canReveal() {
    if (!isCapsule) return true;
    if (unlockTime == null) return true;
    return DateTime.now().isAfter(unlockTime!);
  }

  Duration timeUntilUnlock() {
    if (unlockTime == null) return Duration.zero;
    final diff = unlockTime!.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'chat_id': chatId,
      'sender_id': senderId,
      'sender_name': senderName,
      'text': text,
      'type': type.name,
      'media_url': mediaUrl,
      'timestamp': timestamp.toIso8601String(),
      'read_by': readBy,
      'is_capsule': isCapsule,
      'unlock_time': unlockTime?.toIso8601String(),
      'capsule_title': capsuleTitle,
    };
  }

  factory MessageModel.fromMap(Map<String, dynamic> map) {
    return MessageModel(
      id: map['id'].toString(),
      chatId: map['chat_id'].toString(),
      senderId: map['sender_id'] ?? '',
      senderName: map['sender_name'] ?? '',
      text: map['text'] ?? '',
      type: MessageType.values.firstWhere(
            (e) => e.name == (map['type'] ?? 'text'),
        orElse: () => MessageType.text,
      ),
      mediaUrl: map['media_url'] ?? '',
      timestamp: map['timestamp'] != null ? DateTime.parse(map['timestamp']) : DateTime.now(),
      readBy: List<String>.from(map['read_by'] ?? []),
      isCapsule: map['is_capsule'] ?? false,
      unlockTime: map['unlock_time'] != null ? DateTime.parse(map['unlock_time']) : null,
      capsuleTitle: map['capsule_title'] ?? '',
    );
  }
}
