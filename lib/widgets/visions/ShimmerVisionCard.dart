import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class ShimmerVisionCard extends StatelessWidget {
  const ShimmerVisionCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Shimmer.fromColors(
      baseColor:
          theme.cardColor.withValues(), // Match the event card background
      highlightColor: theme.cardColor.withValues(),
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 8.0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.0),
        ),
        elevation: 4.0,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16.0)),
              child: Container(
                color: theme.cardColor,
                height: 180.0, // Placeholder for the video thumbnail
                width: double.infinity,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    color: theme.cardColor,
                    height: 16.0,
                    width: 150.0, // Placeholder for the title
                    margin: const EdgeInsets.only(bottom: 8.0),
                  ),
                  Row(
                    children: [
                      Container(
                        color: theme.cardColor,
                        height: 12.0,
                        width: 40.0, // Placeholder for the avatar
                        margin: const EdgeInsets.only(right: 8.0),
                      ),
                      Container(
                        color: theme.cardColor,
                        height: 14.0,
                        width: 80.0, // Placeholder for the username
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
