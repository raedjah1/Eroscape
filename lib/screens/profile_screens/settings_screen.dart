import 'package:flutter/material.dart';
import 'package:pov/screens/profile_screens/edit_profile_screen.dart';
import 'package:pov/screens/profile_screens/language_settings_screen.dart';
import 'package:pov/screens/profile_screens/notification_settings.dart';
import 'package:pov/screens/profile_screens/security_privacy_screen.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/LanguageProvider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final languageProvider = Provider.of<LanguageProvider>(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: LocalizedText(
          AppStrings.settings,
          style: theme.textTheme.titleLarge?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildSettingsOption(
            context,
            Icons.person_outline,
            AppStrings.editProfile,
            () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const EditProfileScreen()),
            ),
          ),
          _buildSettingsOption(
            context,
            Icons.notifications_none_outlined,
            AppStrings.notifications,
            () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const NotificationSettingsScreen()),
            ),
          ),
          _buildSettingsOption(
            context,
            Icons.security_outlined,
            AppStrings.securityAndPrivacy,
            () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const SecurityPrivacyScreen()),
            ),
          ),
          _buildSettingsOption(
            context,
            Icons.language_outlined,
            AppStrings.language,
            () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const LanguageSettingsScreen(),
              ),
            ),
            subtitle: languageProvider.getCurrentLanguageName(),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsOption(
    BuildContext context,
    IconData icon,
    String title,
    VoidCallback onTap, {
    String? subtitle,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        leading: Icon(icon, color: colorScheme.onSurface),
        title: LocalizedText(
          title,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurface,
              ),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurface.withOpacity(0.6),
                    ),
              )
            : null,
        trailing: Icon(
          Icons.arrow_forward_ios_rounded,
          color: colorScheme.onSurface,
          size: 16,
        ),
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }
}
