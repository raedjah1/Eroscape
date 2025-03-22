import 'package:flutter/material.dart';
import 'package:pov/screens/authentication_screens/login_screen.dart';
import 'package:pov/screens/creator/main_screen.dart';
import 'package:pov/screens/profile_screens/first_time_profile_screen.dart';
import 'package:pov/screens/spectator_screens/home_screen.dart';
import 'package:pov/utils/fade_page_route.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:pov/onboarding/language_selection_screen.dart';

class NavigationService {
  /// Saves the profile completion status flag
  static Future<void> saveProfileCompletionStatus(bool completed) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('profile_setup_completed', completed);
  }

  /// Checks if the user has completed profile setup
  static Future<bool> isProfileSetupCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('profile_setup_completed') ?? false;
  }
  
  /// Checks if the user has completed language selection
  static Future<bool> isLanguageSelectionCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('language_selection_completed') ?? false;
  }

  /// Determines if a username indicates an incomplete profile
  /// (either null or email format)
  static bool needsProfileSetup(String? username) {
    if (username == null || username.trim().isEmpty) return true;
    
    // Check if username is in email format
    if (RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(username)) return true;
    
    return false;
  }
  
  /// Simple check to verify if a token might be valid
  /// This doesn't make a network call, just checks if the token exists and has a sensible format
  static Future<bool> isTokenPotentiallyValid() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      // If no token, it's definitely not valid
      if (token == null || token.isEmpty) return false;
      
      // Check if token has a basic valid structure (this is a simple check, not full validation)
      if (token.length < 10) return false; // Too short to be valid
      
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Navigate based on user authentication status and profile completion
  static Future<void> navigateAfterAuthentication(BuildContext context, {bool useTransition = true}) async {
    try {
      // First check if language selection is completed
      final isLanguageSelected = await isLanguageSelectionCompleted();
      
      if (!isLanguageSelected) {
        // Language not selected yet, show language selection screen
        _navigateTo(context, const OnboardingLanguageScreen(), useTransition);
        return;
      }
      
      // Check if token seems valid
      final isTokenValid = await isTokenPotentiallyValid();
      
      if (!isTokenValid) {
        // Token invalid or missing, go to login
        _navigateTo(context, const LoginScreen(), useTransition);
        return;
      }
      
      final prefs = await SharedPreferences.getInstance();
      final username = prefs.getString('username');
      final userMode = prefs.getString('user_mode') ?? 'spectator';
      
      // Check if profile needs setup
      if (needsProfileSetup(username)) {
        _navigateTo(
          context, 
          FirstTimeProfileScreen(isCreatorMode: userMode == 'creator'),
          useTransition
        );
        return;
      }
      
      // User has a complete profile - go to main screen based on mode
      if (userMode == 'creator') {
        _navigateTo(context, const CreatorMainScreen(), useTransition);
      } else {
        _navigateTo(context, HomeScreen(), useTransition);
      }
    } catch (e) {
      // On any error, fail safely to login screen
      _navigateTo(context, const LoginScreen(), useTransition);
    }
  }
  
  // Helper method to navigate with either FadePageRoute or MaterialPageRoute
  static void _navigateTo(BuildContext context, Widget destination, bool useTransition) {
    Navigator.pushReplacement(
      context,
      useTransition 
          ? FadePageRoute(destination)
          : MaterialPageRoute(builder: (context) => destination),
    );
  }
} 