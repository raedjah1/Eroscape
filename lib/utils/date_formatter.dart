import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pov/utils/app_localizations.dart';
import 'package:pov/utils/app_strings.dart';

/// A utility class for formatting dates in a localized way.
class DateFormatter {
  /// Formats a date as a string based on the current locale.
  /// 
  /// If [locale] is not provided, it will use the default locale.
  static String formatDate(DateTime date, {Locale? locale}) {
    final languageCode = locale?.languageCode ?? 'en';
    
    try {
      return DateFormat.yMMMd(languageCode).format(date);
    } catch (e) {
      // Fallback to English if the locale is not supported by intl
      return DateFormat.yMMMd('en').format(date);
    }
  }

  /// Formats a date as a string with time based on the current locale.
  /// 
  /// If [locale] is not provided, it will use the default locale.
  static String formatDateTime(DateTime date, {Locale? locale}) {
    final languageCode = locale?.languageCode ?? 'en';
    
    try {
      return DateFormat.yMMMd(languageCode).add_jm().format(date);
    } catch (e) {
      // Fallback to English if the locale is not supported by intl
      return DateFormat.yMMMd('en').add_jm().format(date);
    }
  }

  /// Returns a relative time string (e.g., "2 hours ago") based on the current locale.
  /// 
  /// Uses the AppLocalizations to translate time units.
  static String getRelativeTime(BuildContext context, DateTime dateTime) {
    final localizations = AppLocalizations.of(context);
    if (localizations == null) {
      return _getRelativeTimeEnglish(dateTime);
    }

    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return "${difference.inSeconds} ${localizations.translate(AppStrings.secondsAgo)}";
    } else if (difference.inMinutes < 60) {
      return "${difference.inMinutes} ${localizations.translate(AppStrings.minutesAgo)}";
    } else if (difference.inHours < 24) {
      return "${difference.inHours} ${localizations.translate(AppStrings.hoursAgo)}";
    } else if (difference.inDays < 2) {
      return localizations.translate(AppStrings.yesterday);
    } else if (difference.inDays < 30) {
      return "${difference.inDays} ${localizations.translate(AppStrings.daysAgo)}";
    } else {
      return formatDate(dateTime);
    }
  }

  /// Fallback method for getting relative time in English
  static String _getRelativeTimeEnglish(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return "${difference.inSeconds} seconds ago";
    } else if (difference.inMinutes < 60) {
      return "${difference.inMinutes} minutes ago";
    } else if (difference.inHours < 24) {
      return "${difference.inHours} hours ago";
    } else if (difference.inDays < 2) {
      return "yesterday";
    } else if (difference.inDays < 30) {
      return "${difference.inDays} days ago";
    } else {
      return DateFormat.yMMMd().format(dateTime);
    }
  }
}

/// String constants for date formatting
class AppStrings {
  static const String now = "now";
  static const String today = "today";
  static const String yesterday = "yesterday";
  static const String daysAgo = "daysAgo";
  static const String hoursAgo = "hoursAgo";
  static const String minutesAgo = "minutesAgo";
  static const String secondsAgo = "secondsAgo";
} 