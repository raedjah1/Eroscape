import 'package:flutter/material.dart';
import 'package:pov/utils/date_formatter.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/LanguageProvider.dart';

/// A widget that displays a date in a localized format.
/// 
/// This widget automatically formats the date based on the current locale.
class LocalizedDateText extends StatelessWidget {
  /// The date to display.
  final DateTime date;
  
  /// Whether to include the time in the formatted date.
  final bool includeTime;
  
  /// Whether to show the date as a relative time (e.g., "2 hours ago").
  final bool useRelativeTime;
  
  /// The text style to apply to the formatted date.
  final TextStyle? style;
  
  /// The text alignment.
  final TextAlign? textAlign;
  
  /// How to handle overflow.
  final TextOverflow? overflow;
  
  /// The maximum number of lines.
  final int? maxLines;
  
  /// Whether the text should break at soft line breaks.
  final bool? softWrap;

  const LocalizedDateText({
    super.key,
    required this.date,
    this.includeTime = false,
    this.useRelativeTime = false,
    this.style,
    this.textAlign,
    this.overflow,
    this.maxLines,
    this.softWrap,
  });

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final locale = Locale(languageProvider.currentLanguageCode);
    
    String formattedDate;
    
    if (useRelativeTime) {
      formattedDate = DateFormatter.getRelativeTime(context, date);
    } else if (includeTime) {
      formattedDate = DateFormatter.formatDateTime(date, locale: locale);
    } else {
      formattedDate = DateFormatter.formatDate(date, locale: locale);
    }
    
    return Text(
      formattedDate,
      style: style,
      textAlign: textAlign,
      overflow: overflow,
      maxLines: maxLines,
      softWrap: softWrap,
    );
  }
}

/// Example of how to use the LocalizedDateText widget:
/// 
/// ```dart
/// // Display a date in the current locale
/// LocalizedDateText(
///   date: DateTime.now(),
///   style: TextStyle(fontWeight: FontWeight.bold),
/// )
/// 
/// // Display a date with time
/// LocalizedDateText(
///   date: DateTime.now(),
///   includeTime: true,
/// )
/// 
/// // Display a relative time (e.g., "2 hours ago")
/// LocalizedDateText(
///   date: DateTime.now().subtract(const Duration(hours: 2)),
///   useRelativeTime: true,
/// )
/// ``` 