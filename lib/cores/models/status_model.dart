enum StatusType { text, image, video }

class StatusModel {
  final String id;
  final String userId;
  final StatusType type;
  final String mediaUrl;
  final String textContent;
  final String backgroundColor; // hex, e.g. "#3B1E5E"
  final DateTime createdAt;
  final DateTime expiresAt;

  StatusModel({
    required this.id,
    required this.userId,
    this.type = StatusType.text,
    this.mediaUrl = '',
    this.textContent = '',
    this.backgroundColor = '#3B1E5E',
    DateTime? createdAt,
    DateTime? expiresAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        expiresAt = expiresAt ?? DateTime.now().add(const Duration(hours: 24));

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'type': type.name,
      'media_url': mediaUrl,
      'text_content': textContent,
      'background_color': backgroundColor,
      'created_at': createdAt.toIso8601String(),
      'expires_at': expiresAt.toIso8601String(),
    };
  }

  factory StatusModel.fromMap(Map<String, dynamic> map) {
    return StatusModel(
      id: map['id'].toString(),
      userId: map['user_id'] ?? '',
      type: StatusType.values.firstWhere(
            (e) => e.name == (map['type'] ?? 'text'),
        orElse: () => StatusType.text,
      ),
      mediaUrl: map['media_url'] ?? '',
      textContent: map['text_content'] ?? '',
      backgroundColor: map['background_color'] ?? '#3B1E5E',
      createdAt: map['created_at'] != null ? DateTime.parse(map['created_at']) : DateTime.now(),
      expiresAt: map['expires_at'] != null
          ? DateTime.parse(map['expires_at'])
          : DateTime.now().add(const Duration(hours: 24)),
    );
  }
}
