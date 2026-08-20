import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import '../../utils/constants.dart';
import 'supabase_service.dart';
import '../models/user_model.dart';

class AuthService {
  final _client = SupabaseService.client;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  /// Edge Functions normally return a Map (parsed JSON), but if the
  /// function's Content-Type header is ever missing, the client SDK falls
  /// back to returning the raw response as a String - this normalizes
  /// either case so the rest of the code never has to worry about it.
  Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is String) return jsonDecode(data) as Map<String, dynamic>;
    throw Exception('Unexpected response format: $data');
  }

  /// Step 1: request a 6-digit code be emailed to [email] via the
  /// send-otp Edge Function (which itself uses EmailJS to deliver it).
  Future<void> sendOtp(String email) async {
    final response = await _client.functions.invoke(
      'send-otp',
      body: {'email': email},
    );
    if (response.status != 200) {
      final map = _asMap(response.data);
      throw Exception(map['error'] ?? 'Failed to send code');
    }
  }

  /// Step 2: verify the code the user typed in. Returns true if this was
  /// a brand-new account (so the caller can prompt for a display name).
  Future<bool> verifyOtpAndSignIn(String email, String otp) async {
    final response = await _client.functions.invoke(
      'verify-otp',
      body: {'email': email, 'otp': otp},
    );

    final data = _asMap(response.data);

    if (response.status != 200) {
      throw Exception(data['error'] ?? 'Invalid or expired code');
    }

    final tokenHash = data['tokenHash'] as String;
    final isNewUser = data['isNewUser'] as bool;

    // Exchange the server-issued token for a real Supabase session.
    await _client.auth.verifyOTP(
      tokenHash: tokenHash,
      type: OtpType.magiclink,
    );

    if (isNewUser) {
      final uid = SupabaseService.currentUserId!;
      final profile = UserModel(id: uid, name: email.split('@').first, email: email);
      await _client.from(SupabaseTables.profiles).insert(profile.toMap());
    } else {
      final uid = SupabaseService.currentUserId;
      if (uid != null) {
        await _client.from(SupabaseTables.profiles).update({'status': 'online'}).eq('id', uid);
      }
    }

    // Link this device's OneSignal subscription to the Supabase user id
    // (External ID), so backend push notifications can target them.
    // OneSignal has no web implementation, so this is skipped on web.
    if (!kIsWeb) {
      final uid = SupabaseService.currentUserId;
      if (uid != null) {
        await OneSignal.login(uid);
      }
    }

    return isNewUser;
  }

  /// Used right after signup (isNewUser == true) to save the name the
  /// user picks on the "complete your profile" screen.
  Future<void> updateDisplayName(String name) async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) return;
    await _client.from(SupabaseTables.profiles).update({'name': name}).eq('id', uid);
  }
    ///logout service
  Future<void> logout() async {
    final uid = SupabaseService.currentUserId;
    if (uid != null) {
      await _client.from(SupabaseTables.profiles).update({
        'status': 'offline',
        'last_seen': DateTime.now().toIso8601String(),
      }).eq('id', uid);
    }
    await _client.auth.signOut();
    if (!kIsWeb) {
      await OneSignal.logout();
    }
  }
    ///get current profile service
  Future<UserModel?> getCurrentProfile() async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) return null;
    final data = await _client.from(SupabaseTables.profiles).select().eq('id', uid).single();
    return UserModel.fromMap(data);
  }
}
