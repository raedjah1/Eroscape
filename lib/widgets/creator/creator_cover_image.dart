import 'package:flutter/material.dart';

class CreatorCoverImage extends StatelessWidget {
  final String? coverImageUrl;

  const CreatorCoverImage({Key? key, this.coverImageUrl}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      height: 220.0, // Slightly increased height for a more dramatic effect
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20.0), // Rounded corners for a modern look
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2), // Soft shadow for depth
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20.0),
        child: Stack(
          fit: StackFit.expand,
          children: [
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
                return Center(
                  child: CircularProgressIndicator(
                    color: theme.colorScheme.primary,
                    strokeWidth: 2.0,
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

