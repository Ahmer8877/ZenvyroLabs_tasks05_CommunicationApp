import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/supabase_service.dart';
import '../../main.dart' show savePlayerIdToProfile;

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  UserModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => SupabaseService.isLoggedIn;

  ///load current profile
  Future<void> loadCurrentProfile() async {
    _currentUser = await _authService.getCurrentProfile();
    notifyListeners();
  }

  /// Step 1 of login/signup: request an OTP code be emailed.
  Future<bool> sendOtp(String email) async {
    _setLoading(true);
    try {
      await _authService.sendOtp(email);
      _errorMessage = null;
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Step 2: verify the code. Returns null on failure, otherwise true if
  /// this was a brand-new account (caller should prompt for a name next).
  Future<bool?> verifyOtp(String email, String otp) async {
    _setLoading(true);
    try {
      final isNewUser = await _authService.verifyOtpAndSignIn(email, otp);
      await loadCurrentProfile();
      await savePlayerIdToProfile();
      _errorMessage = null;
      return isNewUser;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _setLoading(false);
    }
  }
      ///complete profile
  Future<void> completeProfile(String name) async {
    await _authService.updateDisplayName(name);
    await loadCurrentProfile();
  }
    ///logout user
  Future<void> logout() async {
    await _authService.logout();
    _currentUser = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
