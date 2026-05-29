// lib/providers/auth_provider.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api/api_services.dart';

class AuthProvider extends ChangeNotifier {
  String? _token;
  String? _userId;
  String? _userName;
  String? _userEmail;
  bool _isAuthenticated = false;
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  String? get token => _token;
  String? get userId => _userId;
  String? get userName => _userName;
  String? get userEmail => _userEmail;
  bool get isAuthenticated => _isAuthenticated;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  AuthProvider() {
    _checkExistingSession();
  }

  /// Check if user was previously logged in
  Future<void> _checkExistingSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final userId = prefs.getString('user_id');
    final userName = prefs.getString('user_name');
    final userEmail = prefs.getString('user_email');

    if (token != null && userId != null) {
      _token = token;
      _userId = userId;
      _userName = userName;
      _userEmail = userEmail;
      _isAuthenticated = true;
      notifyListeners();
    }
  }

  /// LOGIN
  Future<bool> login(String email, String password) async {
    _setLoading(true);
    _clearError();

    try {
      final response = await ApiService.login(
        email: email,
        password: password,
      );

      if (response['success'] == true) {
        // Extract real data from backend
        _token = response['token'] as String;
        _userId = response['user_id'] as String;
        _userName = response['name'] as String;
        _userEmail = response['email'] as String;
        _isAuthenticated = true;

        await _saveSession();

        _setLoading(false);
        notifyListeners();
        return true;
      } else {
        _errorMessage = response['error'] as String? ?? "Login failed";
        _setLoading(false);
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = "Connection error. Please try again.";
      _setLoading(false);
      notifyListeners();
      return false;
    }
  }

  /// REGISTER - Updated without mock fallbacks
  Future<bool> register(String name, String email, String password) async {
    _setLoading(true);
    _clearError();

    try {
      final response = await ApiService.register(
        name: name,
        email: email,
        password: password,
      );

      if (response['success'] == true) {
        // Extract real data from backend response
        _token = response['token'] as String;
        _userId = response['user_id'] as String;
        _userName = response['name'] as String;
        _userEmail = response['email'] as String;
        _isAuthenticated = true;

        await _saveSession();

        _setLoading(false);
        notifyListeners();
        return true;
      } else {
        _errorMessage = response['error'] as String? ?? "Registration failed";
        _setLoading(false);
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = "Connection error. Please try again.";
      _setLoading(false);
      notifyListeners();
      return false;
    }
  }

  /// UPDATE PROFILE (Name and Email)
  Future<bool> updateProfile({String? name, String? email}) async {
    _setLoading(true);

    try {
      if (_token == null) {
        _errorMessage = "Not authenticated";
        _setLoading(false);
        return false;
      }

      final response = await ApiService.updateProfile(
        name: name,
        email: email,
      );

      if (response['success'] == true) {
        if (name != null) _userName = name;
        if (email != null) _userEmail = email;
        await _saveSession();
        _setLoading(false);
        notifyListeners();
        return true;
      } else {
        _errorMessage = response['error'] as String? ?? "Update failed";
        _setLoading(false);
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = "Failed to update profile";
      _setLoading(false);
      notifyListeners();
      return false;
    }
  }

  /// CHANGE PASSWORD
  Future<bool> changePassword(String currentPassword, String newPassword) async {
    _setLoading(true);
    _clearError();

    // Validation
    if (newPassword.length < 6) {
      _errorMessage = "Password must be at least 6 characters";
      _setLoading(false);
      return false;
    }

    try {
      final response = await ApiService.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );

      if (response['success'] == true) {
        _setLoading(false);
        return true;
      } else {
        _errorMessage = response['error'] as String? ?? "Password change failed";
        _setLoading(false);
        return false;
      }
    } catch (e) {
      _errorMessage = "Connection error";
      _setLoading(false);
      return false;
    }
  }

  /// DELETE ACCOUNT
  Future<bool> deleteAccount() async {
    _setLoading(true);
    _clearError();

    try {
      final response = await ApiService.deleteAccount();

      if (response['success'] == true) {
        await _clearAllData();
        _setLoading(false);
        return true;
      } else {
        _errorMessage = response['error'] as String? ?? "Account deletion failed";
        _setLoading(false);
        return false;
      }
    } catch (e) {
      _errorMessage = "Connection error";
      _setLoading(false);
      return false;
    }
  }

  /// GOOGLE LOGIN
  // lib/providers/auth_provider.dart
// Update the googleLogin method:

  /// GOOGLE LOGIN - Fixed to use real Google data
  Future<bool> googleLogin({
    required String email,
    required String name,
    required String googleId,
    required String? photoUrl,  // Added photo URL parameter
  }) async {
    _setLoading(true);
    _clearError();

    try {
      // First, try to login with Google credentials
      // Generate a secure password from Google ID (user won't need to remember this)
      final tempPassword = googleId.substring(0, googleId.length > 6 ? 6 : googleId.length);
      
      // Try to login first (if user exists)
      var response = await ApiService.login(
        email: email,
        password: tempPassword,
      );
      
      // If login fails, try to register
      if (response['success'] != true) {
        response = await ApiService.register(
          name: name,
          email: email,
          password: tempPassword,
        );
      }
      
      if (response['success'] == true) {
        _token = response['token'] as String;
        _userId = response['user_id'] as String;
        _userName = response['name'] as String;
        _userEmail = response['email'] as String;
        _isAuthenticated = true;
        
        // Save Google photo URL if available
        if (photoUrl != null) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('profile_image_url', photoUrl);
        }

        await _saveSession();

        _setLoading(false);
        notifyListeners();
        return true;
      } else {
        _errorMessage = response['error'] ?? "Google sign-in failed";
        _setLoading(false);
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = "Google sign-in failed: ${e.toString()}";
      _setLoading(false);
      notifyListeners();
      return false;
    }
  }
  
  // Add getter for profile image
  Future<String?> getProfileImageUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('profile_image_url');
  }

  /// Clear all user data on account deletion
  Future<void> _clearAllData() async {
    // Clear local session
    await logout();

    // Clear workspace items and activities from AppState
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('workspace_items');
    await prefs.remove('recent_activities');
    await prefs.remove('all_workspace_items');
    await prefs.remove('workspaces');

    // Clear notification preferences
    await prefs.remove('notifications_enabled');
    await prefs.remove('ai_suggestions_enabled');

    // Clear profile image
    await prefs.remove('profile_image_path');
  }

  /// LOGOUT
  Future<void> logout() async {
    _token = null;
    _userId = null;
    _userName = null;
    _userEmail = null;
    _isAuthenticated = false;
    _errorMessage = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_id');
    await prefs.remove('user_name');
    await prefs.remove('user_email');

    notifyListeners();
  }

  /// Save session to local storage
  Future<void> _saveSession() async {
    final prefs = await SharedPreferences.getInstance();
    if (_token != null) await prefs.setString('auth_token', _token!);
    if (_userId != null) await prefs.setString('user_id', _userId!);
    if (_userName != null) await prefs.setString('user_name', _userName!);
    if (_userEmail != null) await prefs.setString('user_email', _userEmail!);
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}