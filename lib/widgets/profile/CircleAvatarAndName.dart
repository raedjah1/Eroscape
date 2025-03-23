// The CircleAvatarAndName widget displays a profile picture and name with subscriber count for a Creator. It's a simple widget used for user profiles or creator information display.
//
// Use Case
// Profile Display: Displaying creator's profile picture, username, and subscriber count.
// Interactivity: Allows navigation to the creator's profile screen when the avatar is tapped.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../models/creator.dart';


class CircleAvatarAndName extends StatelessWidget {
  final double radius;
  final Creator creator;
  const CircleAvatarAndName({
    super.key,
    this.radius = 18,
    required this.creator,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        GestureDetector(
          onTap: () {
            // Implement navigation to the profile screen here.
            // Navigator.push(context, MaterialPageRoute(builder: (_)=> ProfileScreen(creator:creator)));
          },
          child: CircleAvatar(
            radius: radius,
            backgroundImage: CachedNetworkImageProvider(creator.profilePicUrl!),
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              creator.username!,
              style: theme.textTheme.bodyLarge!.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${creator.subscribers} subscribers',
              style: theme.textTheme.bodySmall!.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
