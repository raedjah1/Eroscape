import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class CreatorCoverImage extends StatelessWidget {
  final String? coverImageUrl;

  const CreatorCoverImage({super.key, this.coverImageUrl});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      height: 196.0,
      decoration: BoxDecoration(
        borderRadius:
            BorderRadius.circular(20.0), // Rounded corners for a modern look
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2), // Soft shadow for depth
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20.0),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Shimmer for loading state
            if (coverImageUrl == null || coverImageUrl!.isEmpty)
              Shimmer.fromColors(
                baseColor: theme.colorScheme.surfaceVariant,
                highlightColor: theme.colorScheme.onSurface.withOpacity(0.2),
                child: Container(
                  color: theme.colorScheme.surface,
                ),
              ),
            // Cover Image
            Image.network(
              coverImageUrl ?? '',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Image.asset(
                  'assets/images/onboarding_2_background.png', // Default cover image
                  fit: BoxFit.cover,
                );
              },
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return Shimmer.fromColors(
                  baseColor: theme.colorScheme.surfaceVariant,
                  highlightColor: theme.colorScheme.onSurface.withOpacity(0.2),
                  child: Container(
                    color: theme.colorScheme.surface,
                  ),
                );
              },
            ),
            // Gradient Overlay
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.6),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
            // Error icon overlay if the image fails to load
            if (coverImageUrl == null || coverImageUrl!.isEmpty)
              Center(
                child: Icon(
                  Icons.broken_image,
                  color: Colors.white.withOpacity(0.7),
                  size: 48.0,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
