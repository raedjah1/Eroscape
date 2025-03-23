import 'package:flutter/material.dart';
import 'package:pov/providers/LanguageProvider.dart';
import 'package:pov/utils/app_localizations.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:provider/provider.dart';

/// A widget that displays localized text.
/// 
/// This widget makes it easy to use localized text in the app.
/// It automatically translates the text based on the current locale.
/// 
/// Example usage:
/// ```dart
/// LocalizedText(
///   AppStrings.home,
///   style: TextStyle(fontSize: 16),
/// )
/// ```
class LocalizedText extends StatelessWidget {
  /// The key to look up in the localization files.
  final String textKey;
  
  /// The style to apply to the text.
  final TextStyle? style;
  
  /// The text alignment.
  final TextAlign? textAlign;
  
  /// The text overflow behavior.
  final TextOverflow? overflow;
  
  /// The maximum number of lines.
  final int? maxLines;
  
  /// Whether to softwrap the text.
  final bool? softWrap;
  
  const LocalizedText(
    this.textKey, {
    super.key,
    this.style,
    this.textAlign,
    this.overflow,
    this.maxLines,
    this.softWrap,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageProvider>(
      builder: (context, languageProvider, _) {
        final localizations = AppLocalizations.of(context);
        final translatedText = localizations?.translate(textKey) ?? textKey;
        
        // Use a unique key that includes both the text key and language code
        // This forces a rebuild when either changes
        return Text(
          translatedText,
          key: ValueKey('$textKey-${languageProvider.currentLanguageCode}'),
          style: style,
          textAlign: textAlign,
          overflow: overflow,
          maxLines: maxLines,
          softWrap: softWrap,
        );
      },
    );
  }
} 