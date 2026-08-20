import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../utils/constants.dart';

/// Wraps Supabase initialization and gives easy access to the client.
class SupabaseService {
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
      authOptions: const FlutterAuthClientOptions(
        autoRefreshToken: true,
      ),
    );

    // Make sure an old/expired session is refreshed before
    // Realtime streams start using the session.
    await ensureValidSession();
  }

  static SupabaseClient get client => Supabase.instance.client;

  static User? get currentUser => client.auth.currentUser;

  static String? get currentUserId => client.auth.currentUser?.id;

  static bool get isLoggedIn => currentUser != null;

  /// Checks the current session and refreshes it when necessary.
  static Future<bool> ensureValidSession() async {
    try {
      final session = client.auth.currentSession;

      if (session == null) {
        return false;
      }

      if (session.isExpired) {
        await client.auth.refreshSession();
      }

      return client.auth.currentSession != null;
    } catch (e) {
      if(kDebugMode){
        print('Supabase session refresh failed: $e');
      }
      return false;
    }
  }
}