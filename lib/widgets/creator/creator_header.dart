import 'package:flutter/material.dart';
import 'package:numeral/numeral.dart';
import 'package:pov/models/creator.dart';

class CreatorHeader extends StatelessWidget {
  final Creator creator;

  const CreatorHeader({super.key, required this.creator});

  @override
  Widget build(BuildContext context) {
    return CreatorProfileHeader(
      coverImageUrl: creator.coverPicUrl,
      profileImageUrl: creator.profilePicUrl,
      creatorName: creator.username,
      subscriberCount: '${creator.subscribers.numeral()} Subscribers',
      isVerified: creator.isVerified,
      onSubscribe: () {
        // TODO: Implement subscribe functionality
        print('Subscribed to ${creator.username}');
      },
    );
  }
}

class CreatorProfileHeader extends StatelessWidget {
  final String? coverImageUrl;
  final String? profileImageUrl;
  final String? creatorName;
  final String? subscriberCount;
  final bool isVerified;
  final VoidCallback onSubscribe;

  const CreatorProfileHeader({
    Key? key,
    this.coverImageUrl,
    this.profileImageUrl,
    this.creatorName,
    this.subscriberCount,
    this.isVerified = false,
    required this.onSubscribe,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return Stack(
      children: [
        // Cover Image or Default Image
        Container(
          height: 200,
          width: double.infinity,
          decoration: BoxDecoration(
            image: DecorationImage(
              image: NetworkImage(coverImageUrl ?? ''),
              fit: BoxFit.cover,
              onError: (error, stackTrace) {
                // Error handling for image loading
                print('Error loading cover image: $error');
              },
            ),
            color: isDarkMode ? Colors.black12 : Colors.grey[200],
          ),
          child: coverImageUrl == null || coverImageUrl!.isEmpty
              ? Image.asset(
            'assets/images/default_cover.jpg', // Default cover image
            height: 200,
            width: double.infinity,
            fit: BoxFit.cover,
          )
              : null,
        ),
        // Gradient Overlay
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
          bottom: 16,
          left: 16,
          right: 16,
          child: Row(
            children: [
              // Profile Image with Fallback
              CircleAvatar(
                radius: 40,
                backgroundImage: profileImageUrl != null && profileImageUrl!.isNotEmpty
                    ? NetworkImage(profileImageUrl!)
                    : const AssetImage('assets/images/default_avatar.png') as ImageProvider,
                onBackgroundImageError: (error, stackTrace) {
                  // Error handling for profile image
                  print('Error loading profile image: $error');
                },
              ),
              const SizedBox(width: 16),
              // Creator Name and Subscriber Count
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            creatorName ?? 'Unknown Creator',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: isDarkMode ? Colors.white : theme.colorScheme.onSurface,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        if (isVerified)
                          const SizedBox(width: 8),
                        if (isVerified)
                          Icon(
                            Icons.check_circle,
                            color: theme.colorScheme.primary,
                            size: 24,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      subscriberCount ?? '0 Subscribers',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isDarkMode ? Colors.white70 : theme.colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              ),
              // Subscribe Button
              ElevatedButton(
                onPressed: onSubscribe,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12), backgroundColor: theme.colorScheme.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Subscribe',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
