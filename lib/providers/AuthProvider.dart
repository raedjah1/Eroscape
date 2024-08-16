import 'package:flutter/material.dart';
import 'package:pov/services/api/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthProvider with ChangeNotifier {
  final AuthService authService;
  final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey;

  AuthProvider(this.authService, this.scaffoldMessengerKey) {
    _loadPersistedData();
  }

  bool _isAuthenticated = false;
  String _userId = '';
  String _username = '';
  String _profilePicUrl = '';
  String _coverPicUrl = '';

  bool get isAuthenticated => _isAuthenticated;
  String get userId => _userId;
  String get username => _username;
  String get profilePicUrl => _profilePicUrl;
  String get coverPicUrl => _coverPicUrl;

  Future<void> _loadPersistedData() async {
    final prefs = await SharedPreferences.getInstance();
    _isAuthenticated = prefs.getBool('isAuthenticated') ?? false;
    _userId = prefs.getString('userId') ?? '';
    _username = prefs.getString('username') ?? '';
    _profilePicUrl = prefs.getString('profilePicUrl') ?? '';
    _coverPicUrl = prefs.getString('coverPicUrl') ?? '';
    
    print('isAuthenticated: $_isAuthenticated');
    print('userId: $_userId');
    print('username: $_username');
    print('profilePicUrl: $_profilePicUrl');
    print('coverPicUrl: $_coverPicUrl');

    notifyListeners();
  }

  Future<void> _persistData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isAuthenticated', _isAuthenticated);
    await prefs.setString('userId', _userId);
    await prefs.setString('username', _username);
    await prefs.setString('profilePicUrl', _profilePicUrl);
    await prefs.setString('coverPicUrl', _coverPicUrl);
  }

  Future<bool> register(String username, String firstname, String lastname, String email, String password, String confirmPassword) async {
    final response = await authService.register(username, firstname, lastname, email, password,confirmPassword);
    return _handleAuthResponse(response);
  }

  Future<bool> signIn(String username, String password) async {
    final response = await authService.signIn(username, password);
    return _handleAuthResponse(response);
  }

  Future<bool> signInGoogle(String credential) async {
    final response = await authService.signInGoogle(credential);
    return _handleAuthResponse(response);
  }

  Future<bool> signInFacebook(String accessToken) async {
    final response = await authService.signInFacebook(accessToken);
    return _handleAuthResponse(response);
  }

  Future<bool> signInApple(String accessToken, {String? refreshToken}) async {
    final response = await authService.signInApple(accessToken, refreshToken: refreshToken);
    return _handleAuthResponse(response);
  }

  Future<bool> _handleAuthResponse(Map<String, dynamic> response) async {
    if (response.containsKey('error')) {
      _showErrorSnackBar(response['message']);
      return false;
    } else {
      _isAuthenticated = true;
      _userId = response['user_id'].toString();
      _username = response['username'];
      _profilePicUrl = response['profile_picture_url'];
      _coverPicUrl = response['cover_picture_url'];
      
      await _persistData();
      notifyListeners();
      return true;
    }
  }

  Future<void> signOut() async {
    _isAuthenticated = false;
    _userId = '';
    _username = '';
    _profilePicUrl = '';
    _coverPicUrl = '';

    await _persistData();
    notifyListeners();
  }

  void _showErrorSnackBar(String message) {
    scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }
}