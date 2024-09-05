import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/screens/creator_screens/creator_profile_screen.dart'; // Import CreatorProfileScreen

class MiniSubscriptionCard extends StatelessWidget {
  final Creator creator;
  final VoidCallback onUnsubscribe;

  const MiniSubscriptionCard({
    Key? key,
    required this.creator,
    required this.onUnsubscribe,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return GestureDetector(
      onTap: () {
        // Navigate to the CreatorProfileScreen when the card is tapped
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CreatorProfileScreen(creator: creator),
          ),
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Profile Picture
          Stack(
            alignment: Alignment.center,
            children: [
              CircleAvatar(
                radius: 32, // Profile picture size
                backgroundImage: NetworkImage(creator.profilePicUrl ?? ''),
                onBackgroundImageError: (_, __) {
                  // Handle error
                },
                child: creator.profilePicUrl == null
                    ? Image.asset('assets/images/Creator.png', fit: BoxFit.cover) // Fallback image
                    : null,
              ),
              // Unsubscribe Button Positioned Over Profile Picture
              Positioned(
                bottom: -2,
                right: -2,
                child: GestureDetector(
                  onTap: onUnsubscribe,
                  child: Container(
                    padding: const EdgeInsets.all(4), // Button padding
                    decoration: BoxDecoration(
                      color: colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle,
                      size: 18, // Icon size
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
