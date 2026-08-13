import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/supabase_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  UserModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => SupabaseService.isLoggedIn;

  ///load current profile from Supabase
  Future<void> loadCurrentProfile() async {
    _currentUser = await _authService.getCurrentProfile();
    notifyListeners();
  }
      ///sign up new user
  Future<bool> signUp({required String name, required String email, required String password}) async {
    _setLoading(true);
    try {
      _currentUser = await _authService.signUp(name: name, email: email, password: password);
      _errorMessage = null;
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _setLoading(false);
    }
  }
        ///login user
  Future<bool> login({required String email, required String password}) async {
    _setLoading(true);
    try {
      _currentUser = await _authService.login(email: email, password: password);
      _errorMessage = null;
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _setLoading(false);
    }
  }
      ///logout user
  Future<void> logout() async {
    await _authService.logout();
    _currentUser = null;
    notifyListeners();
  }
      ///update user profile
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
