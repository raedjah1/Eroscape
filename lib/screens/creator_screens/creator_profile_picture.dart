import 'package:flutter/material.dart';

class CreatorProfilePicture extends StatelessWidget {
  final String? profileImageUrl;

  const CreatorProfilePicture({Key? key, this.profileImageUrl})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Positioned(
      bottom: -50, // Positioning it partially overlapping the cover image
      left: MediaQuery.of(context).size.width / 2 - 50, // Centering the image
      child: CircleAvatar(
        radius: 50,
        backgroundColor: colorScheme.surface,
        child: CircleAvatar(
          radius: 48,
          backgroundImage:
              profileImageUrl != null && profileImageUrl!.isNotEmpty
                  ? NetworkImage(profileImageUrl!)
                  : const AssetImage('assets/images/default_avatar.png')
                      as ImageProvider,
          onBackgroundImageError: (_, __) {
            // Error handling
          },
        ),
      ),
    );
  }
}
