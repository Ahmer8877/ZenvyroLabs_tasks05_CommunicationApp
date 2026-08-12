/// Supabase project credentials.
/// MANUAL STEP: replace these with your own project's values from
/// Supabase Dashboard -> Project Settings -> API.
class SupabaseConfig {
  static const String url = 'https://puxdmabrrnxaikqnmgkr.supabase.co';
  static const String anonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InB1eGRtYWJycm54YWlrcW5tZ2tyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODYzNDMwMTEsImV4cCI6MjEwMTkxOTAxMX0.8e3NGQGsGgTeCnL5bk4QnDm9t5Qg8eaBALsSQ1z96Is';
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
