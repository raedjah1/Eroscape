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

  // Cache for transformed keys to avoid repeated string operations
  final Map<String, String> _keyTransformCache = {};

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
        print('Using cached translations for ${locale.languageCode} with ${_localizedStrings.length} entries');
        return true;
      }
      
      // Load the language JSON file from the "lang" folder
      String jsonString;
      try {
        jsonString = await rootBundle.loadString('assets/lang/${locale.languageCode}.json');
        print('Loaded language file for ${locale.languageCode}');
      } catch (e) {
        print('Error loading language file for ${locale.languageCode}: $e');
        // If the language file doesn't exist, fall back to English
        jsonString = await rootBundle.loadString('assets/lang/en.json');
        print('Falling back to English language file');
      }
      
      Map<String, dynamic> jsonMap = json.decode(jsonString);

      _localizedStrings = jsonMap.map((key, value) {
        return MapEntry(key, value.toString());
      });
      
      // Cache the loaded strings
      _cache[locale.languageCode] = _localizedStrings;
      print('Cached translations for ${locale.languageCode} with ${_localizedStrings.length} entries');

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
        print('Cached fallback English translations with ${_localizedStrings.length} entries');
        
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
    // First try direct key lookup
    String? translation = _localizedStrings[key];
    
    // If not found, try transformed versions of the key
    if (translation == null) {
      // Check if we've already calculated a transformed version for this key
      final cachedKey = _keyTransformCache[key];
      if (cachedKey != null) {
        translation = _localizedStrings[cachedKey];
      } else {
        // Try common key transformations
        final transformedKeys = _getTransformedKeys(key);
        
        // Try each transformed key
        for (final transformedKey in transformedKeys) {
          translation = _localizedStrings[transformedKey];
          if (translation != null) {
            // Cache the successful transformation for this key
            _keyTransformCache[key] = transformedKey;
            break;
          }
        }
      }
      
      if (translation == null) {
        // Log missing translation, but not too verbosely for common keys
        // to avoid console spam
        print('Missing translation for key: "$key" in ${locale.languageCode}');
      }
    }
    
    return translation ?? key;
  }
  
  // Get various transformations of a key that might match the JSON file
  List<String> _getTransformedKeys(String key) {
    final result = <String>[];
    
    // Handle specific problematic keys directly
    switch (key) {
      case "Popular Hashtags":
        result.add("popularHashtags");
        break;
      case "Popular Creators":
        result.add("popularCreators");
        break;
      case "Trending":
        result.add("trending");
        break;
      case "Discover":
        result.add("discover");
        break;
      case "Home":
        result.add("home");
        break;
      case "Highlights":
        result.add("highlights");
        break;
      case "Subscriptions":
        result.add("subscriptions");
        break;
      case "Calendar":
        result.add("calendar");
        break;
      case "Events":
        result.add("events");
        break;
      default:
        // Try lowercase version for other keys
        result.add(key.toLowerCase());
        
        // Try camelCase version (e.g. "Popular Hashtags" -> "popularHashtags")
        final words = key.split(' ');
        if (words.length > 1) {
          final camelCase = words.first.toLowerCase() + 
            words.skip(1).map((w) => w.isNotEmpty 
              ? w[0].toUpperCase() + w.substring(1).toLowerCase() 
              : '').join('');
          result.add(camelCase);
        }
    }
    
    // Add any other transformations here if needed
    
    return result;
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
    print('Clearing AppLocalizations cache (${_cache.keys.join(", ")})');
    _cache.clear();
    print('Cache cleared successfully');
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

  // Debug function to print all loaded translations for the current locale
  void dumpTranslations() {
    print('===== All translations for ${locale.languageCode} =====');
    final keys = _localizedStrings.keys.toList()..sort();
    for (final key in keys) {
      print('$key: ${_localizedStrings[key]}');
    }
    print('===== End of translations dump =====');
  }
  
  // Debug function to check if specific keys exist in the translations
  void checkKeys(List<String> keysToCheck) {
    print('===== Checking keys for ${locale.languageCode} =====');
    for (final key in keysToCheck) {
      final directMatch = _localizedStrings[key];
      final lcMatch = _localizedStrings[key.toLowerCase()];
      
      // Try to generate camelCase version
      String? camelCaseKey;
      final words = key.split(' ');
      if (words.length > 1) {
        camelCaseKey = words.first.toLowerCase() + 
          words.skip(1).map((w) => w.isNotEmpty 
            ? w[0].toUpperCase() + w.substring(1).toLowerCase() 
            : '').join('');
      }
      
      final camelCaseMatch = camelCaseKey != null ? _localizedStrings[camelCaseKey] : null;
      
      print('Key: "$key"');
      print('  Direct match: ${directMatch != null ? '"$directMatch"' : 'null'}');
      print('  Lowercase match (${key.toLowerCase()}): ${lcMatch != null ? '"$lcMatch"' : 'null'}');
      if (camelCaseKey != null) {
        print('  CamelCase match ($camelCaseKey): ${camelCaseMatch != null ? '"$camelCaseMatch"' : 'null'}');
      }
      print('------------------------');
    }
    print('===== End of key check =====');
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