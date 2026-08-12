import 'package:supabase_flutter/supabase_flutter.dart';

import '../../utils/constants.dart';

/// Wraps Supabase initialization and gives easy access to the client
/// from anywhere in the app via `SupabaseService.client`.
class SupabaseService {
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
    );
  }

  static SupabaseClient get client => Supabase.instance.client;

  static User? get currentUser => client.auth.currentUser;

  static String? get currentUserId => client.auth.currentUser?.id;

  static bool get isLoggedIn => currentUser != null;
}
