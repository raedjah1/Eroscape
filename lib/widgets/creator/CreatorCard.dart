import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/screens/creator_screens/creator_profile_screen.dart'; // Import the CreatorProfileScreen

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/screens/creator_screens/creator_profile_screen.dart'; // Import the CreatorProfileScreen

class CreatorCard extends StatelessWidget {
  final Creator creator;
  final VoidCallback onSubscribe;

  const CreatorCard({
    Key? key,
    required this.creator,
    required this.onSubscribe,
  }) : super(key: key);

  // Utility function to format subscriber numbers
  String formatSubscribers(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}k';
    } else {
      return count.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDarkMode = theme.brightness == Brightness.dark;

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
      child: SizedBox(
        width: 180, // Width adjusted to match the design
        child: Container(
          margin: const EdgeInsets.all(8.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.0),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16.0),
            child: Stack(
              children: [
                // Cover Image
                Image.network(
                  creator.coverPicUrl ?? 'assets/images/Creator.png',
                  height: 150.0,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Image.asset(
                      'assets/images/Creator.png',
                      height: 150.0,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    );
                  },
                ),
                // VR Icon
                if (creator.coverPicUrl != null)
                  Positioned(
                    top: 8.0,
                    right: 8.0,
                    child: Container(
                      padding: const EdgeInsets.all(6.0),
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                      child: SvgPicture.asset(
                        'assets/icons/vr_headset.svg',
                        width: 20.0,
                        height: 20.0,
                        color: Colors.white, // Ensure the icon is visible
                      ),
                    ),
                  ),
                // Gradient Overlay (simplified to avoid shadow-like effects)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          isDarkMode ? Colors.black54 : Colors.white70,
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ),
                // Content Section
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Creator name and verified badge
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                creator.username ?? 'Unknown Creator',
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: isDarkMode ? Colors.white : colorScheme.onSurface,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (creator.isVerified)
                              Icon(
                                Icons.check_circle,
                                color: isDarkMode ? Colors.blueAccent : colorScheme.primary,
                                size: 16.0,
                              ),
                          ],
                        ),
                        const SizedBox(height: 4.0),
                        // Subscriber count
                        Row(
                          children: [
                            Icon(Icons.person, size: 14.0, color: isDarkMode ? Colors.white70 : colorScheme.onSurface.withOpacity(0.7)),
                            const SizedBox(width: 4.0),
                            Text(
                              '${formatSubscribers(creator.subscribers)} Subscribers',
                              style: theme.textTheme.bodySmall?.copyWith(color: isDarkMode ? Colors.white70 : colorScheme.onSurface.withOpacity(0.7)),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8.0),
                        // Subscribe button
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: colorScheme.primary),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.0),
                              ),
                              backgroundColor: isDarkMode ? Colors.transparent : colorScheme.surface,
                            ),
                            onPressed: onSubscribe,
                            child: Text(
                              'Subscribe',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
