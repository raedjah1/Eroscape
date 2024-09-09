import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/screens/creator_screens/creator_profile_screen.dart';

class MiniSubscriptionCard extends StatelessWidget {
  final Creator creator;
  final VoidCallback onUnsubscribe;
  static const int maxNameLength = 10; // Max length before truncation

  const MiniSubscriptionCard({
    Key? key,
    required this.creator,
    required this.onUnsubscribe,
  }) : super(key: key);

  // Function to truncate the creator's name if it's too long
  String _truncateName(String name, int maxLength) {
    if (name.length <= maxLength) {
      return name;
    } else {
      return name.substring(0, maxLength) + '...'; // Concatenate with ellipsis
    }
  }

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
          // Profile Picture with a slight glassy effect and border
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colorScheme.primary.withOpacity(0.21), // Glassy border effect
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 6,
                      spreadRadius: 1,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: CircleAvatar(
                  radius: 32, // Profile picture size
                  backgroundImage: NetworkImage(creator.profilePicUrl ?? ''),
                  onBackgroundImageError: (_, __) {
                    // Handle error
                  },
                  child: creator.profilePicUrl == null
                      ? Image.asset('assets/images/Creator.png', fit: BoxFit.cover) // Fallback image
                      : null,
                ),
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
          const SizedBox(height: 8), // Space between picture and name
          // Creator Name with ellipsis and length truncation
          Text(
            _truncateName(creator.username ?? 'Unknown', maxNameLength), // Truncated name
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis, // Ensure it doesn't overflow
            textAlign: TextAlign.center, // Center the name under the profile picture
          ),
        ],
      ),
    );
  }
}
