class ChatModel {
  final String id;
  final List<String> participantIds;
  final String lastMessage;
  final String lastMessageType; // text, image, video, file, capsule
  final DateTime lastMessageTime;
  final String lastMessageSenderId;
  final bool isGroup;
  final String groupName;
  final String groupPhotoUrl;
  final DateTime createdAt;

  ChatModel({
    required this.id,
    required this.participantIds,
    this.lastMessage = '',
    this.lastMessageType = 'text',
    DateTime? lastMessageTime,
    this.lastMessageSenderId = '',
    this.isGroup = false,
    this.groupName = '',
    this.groupPhotoUrl = '',
    DateTime? createdAt,
  })  : lastMessageTime = lastMessageTime ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'last_message': lastMessage,
      'last_message_type': lastMessageType,
      'last_message_time': lastMessageTime.toIso8601String(),
      'last_message_sender_id': lastMessageSenderId,
      'is_group': isGroup,
      'group_name': groupName,
      'group_photo_url': groupPhotoUrl,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory ChatModel.fromMap(Map<String, dynamic> map, {List<String> participantIds = const []}) {
    return ChatModel(
      id: map['id'].toString(),
      participantIds: participantIds,
      lastMessage: map['last_message'] ?? '',
      lastMessageType: map['last_message_type'] ?? 'text',
      lastMessageTime: map['last_message_time'] != null
          ? DateTime.parse(map['last_message_time'])
          : DateTime.now(),
      lastMessageSenderId: map['last_message_sender_id'] ?? '',
      isGroup: map['is_group'] ?? false,
      groupName: map['group_name'] ?? '',
      groupPhotoUrl: map['group_photo_url'] ?? '',
      createdAt: map['created_at'] != null ? DateTime.parse(map['created_at']) : DateTime.now(),
    );
  }
}
