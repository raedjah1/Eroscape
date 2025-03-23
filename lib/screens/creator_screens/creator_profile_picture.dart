import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:pov/themes/constants.dart';

class CreatorProfilePicture extends StatelessWidget {
  final String? profileImageUrl;

  const CreatorProfilePicture({super.key, this.profileImageUrl});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Positioned(
      bottom: -50,
      left: MediaQuery.of(context).size.width / 2 - 50,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: theme.colorScheme.surface.withOpacity(0.7),
            width: 1.5,
          ),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              theme.colorScheme.surface.withOpacity(0.4),
              theme.colorScheme.surface.withOpacity(0.1),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 10,
              spreadRadius: 0.5,
            ),
          ],
        ),
        child: Container(
          padding: const EdgeInsets.all(1), // Minimal padding for subtle glow effect
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                primaryColorLight.withOpacity(0.15),
                Colors.transparent,
              ],
            ),
          ),
          child: CircleAvatar(
            radius: 50,
            backgroundColor: theme.colorScheme.surface.withOpacity(0.5),
            backgroundImage: profileImageUrl != null && profileImageUrl!.isNotEmpty
                ? CachedNetworkImageProvider(profileImageUrl!)
                : const AssetImage('assets/images/default_avatar.png')
                    as ImageProvider,
          ),
        ),
      ),
    );
  }
}
