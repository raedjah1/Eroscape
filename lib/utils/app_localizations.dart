import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLocalizations {
  final Locale locale;
  Map<String, String> _localizedStrings = {};
  static const String _prefsLanguageCode = 'language_code';
  static Map<String, Map<String, String>> _cache = {};

  AppLocalizations(this.locale);

  // Helper method to keep the code in the widgets concise
  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  // Static member to have a simple access to the delegate from the MaterialApp
  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  Future<bool> load() async {
    try {
      // Check if we have this language in cache
      if (_cache.containsKey(locale.languageCode)) {
        _localizedStrings = _cache[locale.languageCode]!;
        return true;
      }
      
      // Load the language JSON file from the "lang" folder
      String jsonString;
      try {
        jsonString = await rootBundle.loadString('assets/lang/${locale.languageCode}.json');
      } catch (e) {
        print('Error loading language file for ${locale.languageCode}: $e');
        // If the language file doesn't exist, fall back to English
        jsonString = await rootBundle.loadString('assets/lang/en.json');
      }
      
      Map<String, dynamic> jsonMap = json.decode(jsonString);

      _localizedStrings = jsonMap.map((key, value) {
        return MapEntry(key, value.toString());
      });
      
      // Cache the loaded strings
      _cache[locale.languageCode] = _localizedStrings;

      return true;
    } catch (e) {
      print('Error in AppLocalizations.load(): $e');
      // If there's an error, fall back to English
      try {
        String jsonString = await rootBundle.loadString('assets/lang/en.json');
        Map<String, dynamic> jsonMap = json.decode(jsonString);

        _localizedStrings = jsonMap.map((key, value) {
          return MapEntry(key, value.toString());
        });
        
        // Cache the English strings
        _cache['en'] = _localizedStrings;
        
        return true;
      } catch (fallbackError) {
        print('Error loading fallback language file: $fallbackError');
        _localizedStrings = {};
        return false;
      }
    }
  }

  // This method will be called from every widget which needs a localized text
  String translate(String key) {
    return _localizedStrings[key] ?? key;
  }

  // Format a localized string with variables
  String formatString(String key, Map<String, String> variables) {
    String text = translate(key);
    variables.forEach((varKey, varValue) {
      text = text.replaceAll('{$varKey}', varValue);
    });
    return text;
  }

  // Get the current locale
  static Future<Locale> getLocale() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String languageCode = prefs.getString(_prefsLanguageCode) ?? 'en';
    return Locale(languageCode);
  }

  // Change the app locale
  static Future<void> setLocale(String languageCode) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsLanguageCode, languageCode);
    
    // Clear the cache to force reload
    clearCache();
  }
  
  // Clear the cache to force reload of language files
  static void clearCache() {
    _cache.clear();
  }
  
  // Get all supported locales
  static List<Locale> get supportedLocales {
    return [
      const Locale('en', ''), // English
      const Locale('es', ''), // Spanish
      const Locale('fr', ''), // French
      const Locale('de', ''), // German
      const Locale('ja', ''), // Japanese
      const Locale('zh', ''), // Chinese
      const Locale('ar', ''), // Arabic
      const Locale('pt', ''), // Portuguese
      const Locale('ru', ''), // Russian
      const Locale('hi', ''), // Hindi
      const Locale('ko', ''), // Korean
      const Locale('wo', ''), // Wolof
    ];
  }
}

// LocalizationsDelegate is a factory for a set of localized resources
class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    // Include all of your supported language codes here
    return ['en', 'es', 'fr', 'de', 'ja', 'zh', 'ar', 'pt', 'ru', 'hi', 'ko', 'wo'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    // AppLocalizations class is where the JSON loading actually runs
    AppLocalizations localizations = AppLocalizations(locale);
    await localizations.load();
    return localizations;
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
} 