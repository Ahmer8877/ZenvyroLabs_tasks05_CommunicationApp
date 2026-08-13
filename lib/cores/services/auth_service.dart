import 'package:supabase_flutter/supabase_flutter.dart';
import '../../utils/constants.dart';
import 'supabase_service.dart';
import '../models/user_model.dart';

class AuthService {
  final _client = SupabaseService.client;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  /// Sign up a new user and create their profile row.
  Future<UserModel> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signUp(email: email, password: password);
    final user = response.user;
    if (user == null) {
      throw Exception('Sign up failed. Please try again.');
    }

    final profile = UserModel(id: user.id, name: name, email: email);

    await _client.from(SupabaseTables.profiles).insert(profile.toMap());

    return profile;
  }
      ///login
  Future<UserModel> login({required String email, required String password}) async {
    final response = await _client.auth.signInWithPassword(email: email, password: password);
    final user = response.user;
    if (user == null) {
      throw Exception('Login failed. Check your email and password.');
    }

    await _client
        .from(SupabaseTables.profiles)
        .update({'status': 'online'}).eq('id', user.id);

    final data = await _client.from(SupabaseTables.profiles).select().eq('id', user.id).single();
    return UserModel.fromMap(data);
  }
      ///logout
  Future<void> logout() async {
    final uid = SupabaseService.currentUserId;
    if (uid != null) {
      await _client.from(SupabaseTables.profiles).update({
        'status': 'offline',
        'last_seen': DateTime.now().toIso8601String(),
      }).eq('id', uid);
    }
    await _client.auth.signOut();
  }
      ///reset passw
  Future<void> resetPassword(String email) async {
    await _client.auth.resetPasswordForEmail(email);
  }
      ///current profile
  Future<UserModel?> getCurrentProfile() async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) return null;
    final data = await _client.from(SupabaseTables.profiles).select().eq('id', uid).single();
    return UserModel.fromMap(data);
  }
}
