import 'package:flutter/material.dart';
import 'package:pov/utils/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider extends ChangeNotifier {
  static const String _prefsLanguageCode = 'language_code';
  String _currentLanguageCode = 'en';
  bool _isLoading = false;
  
  String get currentLanguageCode => _currentLanguageCode;
  Locale get currentLocale => Locale(_currentLanguageCode);
  bool get isLoading => _isLoading;
  
  LanguageProvider() {
    _loadSavedLanguage();
  }
  
  Future<void> _loadSavedLanguage() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final locale = await AppLocalizations.getLocale();
      _currentLanguageCode = locale.languageCode;
    } catch (e) {
      print('Error loading saved language: $e');
      _currentLanguageCode = 'en';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  Future<void> setLanguage(String languageCode) async {
    if (_currentLanguageCode == languageCode) return;
    
    print('Changing language from $_currentLanguageCode to $languageCode');
    _isLoading = true;
    notifyListeners();
    
    SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (e) {
      print('Error getting SharedPreferences: $e');
      _isLoading = false;
      notifyListeners();
      return;
    }
    
    try {
      // Clear the cache to force reload of language files
      print('Clearing AppLocalizations cache before language change');
      AppLocalizations.clearCache();
      
      // Update the current language code
      _currentLanguageCode = languageCode;
      
      // Save to shared preferences
      await prefs.setString(_prefsLanguageCode, languageCode);
      
      // Set the locale in AppLocalizations
      await AppLocalizations.setLocale(languageCode);
      
      // Force a rebuild immediately
      notifyListeners();
      
      // Force a rebuild after a short delay to ensure the locale change is processed
      await Future.delayed(const Duration(milliseconds: 300));
      
      print('Language changed successfully to $languageCode');
    } catch (e) {
      print('Error setting language: $e');
      // Revert to previous language code on error
      _currentLanguageCode = await prefs.getString(_prefsLanguageCode) ?? 'en';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  // Get the display name of the current language
  String getCurrentLanguageName() {
    switch (_currentLanguageCode) {
      case 'en': return 'English';
      case 'es': return 'Español';
      case 'fr': return 'Français';
      case 'de': return 'Deutsch';
      case 'ja': return '日本語';
      case 'zh': return '中文';
      case 'ar': return 'العربية';
      case 'pt': return 'Português';
      case 'ru': return 'Русский';
      case 'hi': return 'हिन्दी';
      case 'ko': return '한국어';
      case 'wo': return 'Wolof';
      default: return 'English';
    }
  }
} 