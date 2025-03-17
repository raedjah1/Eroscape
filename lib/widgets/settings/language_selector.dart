import 'package:flutter/material.dart';
import 'package:pov/utils/app_localizations.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';

class LanguageSelector extends StatefulWidget {
  final Function(Locale) onLanguageChanged;

  const LanguageSelector({
    super.key,
    required this.onLanguageChanged,
  });

  @override
  State<LanguageSelector> createState() => _LanguageSelectorState();
}

class _LanguageSelectorState extends State<LanguageSelector> {
  String _currentLanguageCode = 'en';

  @override
  void initState() {
    super.initState();
    _loadCurrentLanguage();
  }

  Future<void> _loadCurrentLanguage() async {
    final locale = await AppLocalizations.getLocale();
    setState(() {
      _currentLanguageCode = locale.languageCode;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: LocalizedText(
            AppStrings.settings,
            style: theme.textTheme.titleLarge,
          ),
        ),
        const Divider(),
        ListTile(
          title: const LocalizedText(AppStrings.language),
          subtitle: Text(_getLanguageName(_currentLanguageCode)),
          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          onTap: () => _showLanguageSelector(context),
        ),
      ],
    );
  }

  String _getLanguageName(String languageCode) {
    switch (languageCode) {
      case 'en':
        return 'English';
      case 'es':
        return 'Español';
      case 'fr':
        return 'Français';
      case 'de':
        return 'Deutsch';
      case 'ja':
        return '日本語';
      case 'zh':
        return '中文';
      default:
        return 'English';
    }
  }

  void _showLanguageSelector(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: LocalizedText(
                  AppStrings.language,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const Divider(),
              _buildLanguageOption(context, 'en', 'English'),
              _buildLanguageOption(context, 'es', 'Español'),
              _buildLanguageOption(context, 'fr', 'Français'),
              _buildLanguageOption(context, 'de', 'Deutsch'),
              _buildLanguageOption(context, 'ja', '日本語'),
              _buildLanguageOption(context, 'zh', '中文'),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLanguageOption(BuildContext context, String languageCode, String languageName) {
    return ListTile(
      title: Text(languageName),
      trailing: _currentLanguageCode == languageCode
          ? Icon(Icons.check, color: Theme.of(context).primaryColor)
          : null,
      onTap: () async {
        setState(() {
          _currentLanguageCode = languageCode;
        });
        await AppLocalizations.setLocale(languageCode);
        widget.onLanguageChanged(Locale(languageCode));
        Navigator.pop(context);
      },
    );
  }
} 