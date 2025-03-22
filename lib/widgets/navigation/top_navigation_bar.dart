import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/screens/profile_screens/profile_screen.dart'; // Import the ProfileScreen
import 'package:pov/screens/spectator_screens/home_screen.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';
import 'package:pov/utils/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pov/screens/creator/main_screen.dart';

class TopNavigationBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback onSearchTap;
  final VoidCallback onNotificationsTap;
  final VoidCallback? onUploadTap;
  final String? profileImageUrl;
  final bool showBackButton;
  final bool isCreatorMode;

  const TopNavigationBar({
    super.key,
    required this.title,
    required this.onSearchTap,
    required this.onNotificationsTap,
    this.onUploadTap,
    this.profileImageUrl,
    this.showBackButton = false,
    this.isCreatorMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);
    
    return AppBar(
      leading: showBackButton
          ? IconButton(
              icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface),
              onPressed: () => Navigator.of(context).pop(),
            )
          : Container(),
      leadingWidth: showBackButton ? null : 0,
      backgroundColor: theme.colorScheme.surface,
      elevation: 4,
      shadowColor: Colors.black.withOpacity(0.1),
      title: Text(
        localizations?.translate(title) ?? title,
        style: theme.textTheme.headlineMedium?.copyWith(
          color: theme.colorScheme.onSurface,
          fontWeight: FontWeight.bold,
        ),
      ),
      flexibleSpace: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            color: theme.colorScheme.surface.withOpacity(0.5),
          ),
        ),
      ),
      actions: [
        // Search button
        IconButton(
          icon: const Icon(Icons.search),
          onPressed: onSearchTap,
          tooltip: localizations?.translate(AppStrings.searchTip) ?? AppStrings.searchTip,
        ),
        // Back to spectator mode button (home icon) when in creator mode
        if (isCreatorMode)
          IconButton(
            icon: Icon(
              Icons.home,
              color: theme.colorScheme.primary,
            ),
            onPressed: () async {
              final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
              final success = await profileProvider.toggleUserMode();
              
              if (success) {
                // Navigate to the home screen
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const HomeScreen()),
                  (route) => false,
                );
              } else {
                // If switching failed, show a snackbar
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Could not switch to spectator mode'),
                    duration: Duration(seconds: 2),
                  ),
                );
              }
            },
            tooltip: localizations?.translate(AppStrings.backToSpectator) ?? 'Back to Spectator Mode',
          ),
        // Plus sign - Switch to creator mode when in spectator mode
        if (!isCreatorMode)
          IconButton(
            icon: Icon(
              Icons.add,
              color: theme.colorScheme.primary,
            ),
            onPressed: () async {
              final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
              final success = await profileProvider.toggleCreatorMode();
              
              if (success) {
                // Navigate to the creator main screen
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const CreatorMainScreen()),
                  (route) => false,
                );
              } else {
                // If switching failed, show a snackbar
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Could not switch to creator mode'),
                    duration: Duration(seconds: 2),
                  ),
                );
              }
            },
            tooltip: localizations?.translate(AppStrings.switchToCreatorMode) ?? 'Switch to Creator Mode',
          ),
        // Upload button - Only shown in creator mode and when onUploadTap is provided
        if (isCreatorMode && onUploadTap != null)
          IconButton(
            icon: Icon(
              Icons.add,
              color: theme.colorScheme.primary,
            ),
            onPressed: onUploadTap,
            tooltip: localizations?.translate(AppStrings.createTip) ?? AppStrings.createTip,
          ),
        // Profile button
        IconButton(
          icon: CircleAvatar(
            backgroundImage: profileImageUrl != null && profileImageUrl!.isNotEmpty
                ? CachedNetworkImageProvider(profileImageUrl!)
                : const AssetImage('assets/images/profileIcon.PNG') as ImageProvider,
            radius: 16,
          ),
          onPressed: () async {
            final prefs = await SharedPreferences.getInstance();
            final profilePicUrl = prefs.getString('profile_picture_url') ?? '';

            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ProfileScreen(),
              ),
            );
          },
          tooltip: localizations?.translate(AppStrings.profileTip) ?? AppStrings.profileTip,
        ),
      ],
      iconTheme: IconThemeData(
        color: theme.colorScheme.onSurface,
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
