import 'package:flutter/material.dart';
import 'package:pov/utils/app_localizations.dart';
import 'package:pov/providers/LanguageProvider.dart';
import 'package:provider/provider.dart';

/// A widget that displays localized text and forces a refresh if needed.
/// 
/// This widget is useful for screens where translations sometimes don't load properly.
/// It forces a direct lookup from AppLocalizations instead of using LocalizedText.
class ForcedLocalizedText extends StatelessWidget {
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
  
  const ForcedLocalizedText(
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
    final languageProvider = Provider.of<LanguageProvider>(context);
    final localizations = AppLocalizations.of(context);
    
    // Get the translation directly from AppLocalizations
    final translatedText = localizations?.translate(textKey) ?? textKey;
    
    // Print debugging info if the translation wasn't found but only if it's exactly the same as the key
    // This way we don't log false positives when a translation is found but it's just identical to the key
    if (translatedText == textKey && !_isLikelyEnglishVersion(textKey)) {
      print('ForcedLocalizedText: Translation may be missing for "$textKey" in language: ${languageProvider.currentLanguageCode}');
    }
    
    return Text(
      translatedText,
      key: ValueKey('forced-$textKey-${languageProvider.currentLanguageCode}'),
      style: style,
      textAlign: textAlign,
      overflow: overflow,
      maxLines: maxLines,
      softWrap: softWrap,
    );
  }
  
  // Helper to check if the key is likely just the English version of the text
  // so we don't log false positive missing translations
  bool _isLikelyEnglishVersion(String text) {
    // If it contains spaces, it's likely a phrase not a key
    return text.contains(' ') || 
           // Or if it's all lowercase with no special characters, it might be a key
           (text.toLowerCase() == text && !text.contains('_'));
  }
} 