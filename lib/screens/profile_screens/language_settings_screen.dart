import 'package:flutter/material.dart';
import 'package:pov/utils/app_localizations.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/LanguageProvider.dart';

class LanguageSettingsScreen extends StatefulWidget {
  const LanguageSettingsScreen({super.key});

  @override
  _LanguageSettingsScreenState createState() => _LanguageSettingsScreenState();
}

class _LanguageSettingsScreenState extends State<LanguageSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final languageProvider = Provider.of<LanguageProvider>(context);

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: LocalizedText(
              AppStrings.language,
              style: TextStyle(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          body: ListView(
            children: [
              const SizedBox(height: 16),
              _buildLanguageOption(
                context,
                'English',
                'en',
                languageProvider.currentLanguageCode == 'en',
                languageProvider,
              ),
              _buildLanguageOption(
                context,
                'Español',
                'es',
                languageProvider.currentLanguageCode == 'es',
                languageProvider,
              ),
              _buildLanguageOption(
                context,
                'Français',
                'fr',
                languageProvider.currentLanguageCode == 'fr',
                languageProvider,
              ),
              _buildLanguageOption(
                context,
                'Deutsch',
                'de',
                languageProvider.currentLanguageCode == 'de',
                languageProvider,
              ),
              _buildLanguageOption(
                context,
                '日本語',
                'ja',
                languageProvider.currentLanguageCode == 'ja',
                languageProvider,
              ),
              _buildLanguageOption(
                context,
                '中文',
                'zh',
                languageProvider.currentLanguageCode == 'zh',
                languageProvider,
              ),
              _buildLanguageOption(
                context,
                'العربية',
                'ar',
                languageProvider.currentLanguageCode == 'ar',
                languageProvider,
              ),
              _buildLanguageOption(
                context,
                'Português',
                'pt',
                languageProvider.currentLanguageCode == 'pt',
                languageProvider,
              ),
              _buildLanguageOption(
                context,
                'Русский',
                'ru',
                languageProvider.currentLanguageCode == 'ru',
                languageProvider,
              ),
              _buildLanguageOption(
                context,
                'हिन्दी',
                'hi',
                languageProvider.currentLanguageCode == 'hi',
                languageProvider,
              ),
              _buildLanguageOption(
                context,
                '한국어',
                'ko',
                languageProvider.currentLanguageCode == 'ko',
                languageProvider,
              ),
              _buildLanguageOption(
                context,
                'Wolof',
                'wo',
                languageProvider.currentLanguageCode == 'wo',
                languageProvider,
              ),
            ],
          ),
        ),
        // Show loading indicator when changing language
        if (languageProvider.isLoading)
          Container(
            color: Colors.black54,
            child: const Center(
              child: CircularProgressIndicator(),
            ),
          ),
      ],
    );
  }

  Widget _buildLanguageOption(
    BuildContext context,
    String languageName,
    String languageCode,
    bool isSelected,
    LanguageProvider languageProvider,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: isSelected ? colorScheme.primary.withOpacity(0.1) : null,
      ),
      child: ListTile(
        title: Text(
          languageName,
          style: TextStyle(
            color: colorScheme.onSurface,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        trailing: isSelected
            ? Icon(
                Icons.check_circle,
                color: colorScheme.primary,
              )
            : null,
        onTap: () async {
          if (languageProvider.isLoading) return; // Prevent multiple taps
          await languageProvider.setLanguage(languageCode);
        },
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }
} 