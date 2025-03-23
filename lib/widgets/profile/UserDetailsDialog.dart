// Display user information such as profile picture, and name

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:pov/models/user.dart';
import 'package:pov/utils/image_utils.dart';

class UserDetailsDialog extends StatelessWidget {
  final User user;

  const UserDetailsDialog({
    super.key,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                  child: ImageUtils.buildCachedNetworkImage(
                    imageUrl: user.coverPictureUrl,
                    height: 150,
                    width: double.infinity,
                    backgroundColor: theme.colorScheme.surfaceVariant,
                  ),
                ),
                Positioned(
                  bottom: -40,
                  left: MediaQuery.of(context).size.width / 2 - 40,
                  child: ImageUtils.buildProfileAvatar(
                    profilePicUrl: user.profilePicUrl,
                    radius: 40,
                    backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 60),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    user.username,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    user.bio,
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  _buildUserRole(context),
                  const SizedBox(height: 16),
                  Text(
                    'Sign-in Method: ${user.signInMethod}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserRole(BuildContext context) {
    String roleText = '';
    if (user.isSpectator && user.isCreator) {
      roleText = 'Spectator and Creator';
    } else if (user.isSpectator) {
      roleText = 'Spectator';
    } else if (user.isCreator) {
      roleText = 'Creator';
    }
    return Text(
      roleText,
      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}

