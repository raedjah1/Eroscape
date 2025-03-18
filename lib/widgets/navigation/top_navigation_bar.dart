import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:pov/screens/profile_screens/profile_screen.dart'; // Import the ProfileScreen
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';
import 'package:pov/utils/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TopNavigationBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback onSearchTap;
  final VoidCallback onNotificationsTap;
  final VoidCallback? onUploadTap;
  final String? profileImageUrl;
  final bool showBackButton;

  const TopNavigationBar({
    super.key,
    required this.title,
    required this.onSearchTap,
    required this.onNotificationsTap,
    this.onUploadTap,
    this.profileImageUrl,
    this.showBackButton = false,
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
        // Upload button (plus sign)
        if (onUploadTap != null)
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: onUploadTap,
            tooltip: localizations?.translate(AppStrings.createTip) ?? AppStrings.createTip,
          ),
        // Notifications button with badge count
        // Stack(
        //   children: [
        //     IconButton(
        //       icon: const Icon(Icons.notifications),
        //       onPressed: onNotificationsTap,
        //       tooltip: localizations?.translate(AppStrings.notificationsTip) ?? AppStrings.notificationsTip,
        //     ),
        //     Positioned(
        //       right: 11,
        //       top: 11,
        //       child: Container(
        //         padding: const EdgeInsets.all(2),
        //         decoration: BoxDecoration(
        //           color: Colors.red,
        //           borderRadius: BorderRadius.circular(12),
        //         ),
        //         constraints: const BoxConstraints(
        //           minWidth: 16,
        //           minHeight: 16,
        //         ),
        //         child: const Text(
        //           '3', // Example badge count, adjust dynamically if needed
        //           style: TextStyle(
        //             color: Colors.white,
        //             fontSize: 10,
        //           ),
        //           textAlign: TextAlign.center,
        //         ),
        //       ),
        //     ),
        //   ],
        // ),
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
