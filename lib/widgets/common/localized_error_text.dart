import 'package:flutter/material.dart';
import 'package:pov/providers/LanguageProvider.dart';
import 'package:pov/utils/app_localizations.dart';
import 'package:provider/provider.dart';

/// A widget that displays localized error text with variables.
/// 
/// This widget makes it easy to use localized text with variable replacements.
/// It automatically translates the text based on the current locale and replaces
/// variables in the format {variableName} with their values.
/// 
/// Example usage:
/// ```dart
/// LocalizedErrorText(
///   'errorUpdatingProfile',
///   variables: {'error': errorMessage},
///   style: TextStyle(fontSize: 16),
/// )
/// ```
class LocalizedErrorText extends StatelessWidget {
  /// The key to look up in the localization files.
  final String textKey;
  
  /// The variables to replace in the text.
  final Map<String, String> variables;
  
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
  
  const LocalizedErrorText(
    this.textKey, {
    super.key,
    required this.variables,
    this.style,
    this.textAlign,
    this.overflow,
    this.maxLines,
    this.softWrap,
  });

  @override
  Widget build(BuildContext context) {
    // Get the current language code to force rebuild when language changes
    final languageProvider = Provider.of<LanguageProvider>(context);
    final currentLanguageCode = languageProvider.currentLanguageCode;
    
    final localizations = AppLocalizations.of(context);
    final translatedText = localizations != null 
        ? localizations.formatString(textKey, variables)
        : textKey;
    
    // Use a key based on the language code to force rebuild
    return Text(
      translatedText,
      key: ValueKey('$textKey-$currentLanguageCode-${variables.toString()}'),
      style: style,
      textAlign: textAlign,
      overflow: overflow,
      maxLines: maxLines,
      softWrap: softWrap,
    );
  }
} 