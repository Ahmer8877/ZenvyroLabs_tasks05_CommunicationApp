import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Supabase project credentials.
/// Supabase Dashboard -> Project Settings -> API.
class SupabaseConfig {
  static final String url = dotenv.env['SUPABASE_URL']!;
  static final String anonKey = dotenv.env['SUPABASE_ANOAN_KEY']!;
}

class SupabaseTables {
  static const String profiles = 'profiles';
  static const String chats = 'chats';
  static const String chatParticipants = 'chat_participants';
  static const String messages = 'messages';
}

class StorageBuckets {
  static const String avatars = 'avatars';
  static const String chatMedia = 'chat-media';
}

class AppConstants {
  static const String appName = 'Chronicle';
  static const String appTagline = 'Chat now. Unlock later.';
}

class AgoraConfig {
  static final String appId = dotenv.env['YOUR_AGORA_APP_ID']!;
}
