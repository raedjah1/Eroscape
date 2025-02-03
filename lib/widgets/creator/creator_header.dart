import 'package:cached_network_image/cached_network_image.dart';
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
    super.key,
    this.coverImageUrl,
    this.profileImageUrl,
    this.creatorName,
    this.subscriberCount,
    this.isVerified = false,
    required this.onSubscribe,
  });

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
              image: CachedNetworkImageProvider(coverImageUrl ?? ''),
              fit: BoxFit.cover,
              onError: (error, stackTrace) {
                print('Error loading cover image: $error');
              },
            ),
            color:
                isDarkMode ? Colors.black.withOpacity(0.1) : Colors.grey[100],
          ),
          child: coverImageUrl == null || coverImageUrl!.isEmpty
              ? Image.asset(
                  'assets/images/default_cover.jpg',
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                )
              : null,
        ),
        // Subtle Gradient Overlay
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  isDarkMode
                      ? Colors.black.withOpacity(0.4)
                      : Colors.white.withOpacity(0.5),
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
                backgroundImage:
                    profileImageUrl != null && profileImageUrl!.isNotEmpty
                        ? CachedNetworkImageProvider(profileImageUrl!)
                        : const AssetImage('assets/images/default_avatar.png')
                            as ImageProvider,
                backgroundColor:
                    isDarkMode ? Colors.grey[900] : Colors.grey[100],
                onBackgroundImageError: (error, stackTrace) {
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
                              color: isDarkMode ? Colors.white : Colors.black87,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        if (isVerified) const SizedBox(width: 8),
                        if (isVerified)
                          Icon(
                            Icons.check_circle,
                            color: isDarkMode ? Colors.white : Colors.black87,
                            size: 24,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      subscriberCount ?? '0 Subscribers',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isDarkMode ? Colors.white60 : Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              // Modern Subscribe Button
              ElevatedButton(
                onPressed: onSubscribe,
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  backgroundColor: isDarkMode ? Colors.white : Colors.black87,
                  foregroundColor: isDarkMode ? Colors.black87 : Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Subscribe',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
