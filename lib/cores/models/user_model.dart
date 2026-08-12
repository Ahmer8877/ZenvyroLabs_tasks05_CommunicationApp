class UserModel {
  final String id; // matches Supabase auth.users.id
  final String name;
  final String email;
  final String photoUrl;
  final String bio;
  final String status; // online / offline
  final DateTime lastSeen;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.photoUrl = '',
    this.bio = 'Hey there! I am using Chronicle.',
    this.status = 'offline',
    DateTime? lastSeen,
  }) : lastSeen = lastSeen ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'photo_url': photoUrl,
      'bio': bio,
      'status': status,
      'last_seen': lastSeen.toIso8601String(),
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      photoUrl: map['photo_url'] ?? '',
      bio: map['bio'] ?? '',
      status: map['status'] ?? 'offline',
      lastSeen: map['last_seen'] != null
          ? DateTime.parse(map['last_seen'])
          : DateTime.now(),
    );
  }
}
