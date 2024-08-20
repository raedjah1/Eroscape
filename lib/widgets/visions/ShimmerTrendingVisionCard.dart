import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class ShimmerTrendingVisionCard extends StatelessWidget {
  const ShimmerTrendingVisionCard({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Shimmer.fromColors(
      baseColor: theme.cardColor.withOpacity(0.5),
      highlightColor: theme.cardColor.withOpacity(0.3),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20.0),
          color: theme.cardColor, // Match the shimmer base color
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20.0),
          child: AspectRatio(
            aspectRatio: 16 / 9, // Aspect ratio for consistent size
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Thumbnail Placeholder
                Container(
                  height: 120.0,
                  width: double.infinity,
                  color: theme.cardColor,
                ),
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title placeholder
                      Container(
                        height: 16.0,
                        width: 150.0,
                        color: theme.cardColor,
                        margin: const EdgeInsets.only(bottom: 8.0),
                      ),
                      Row(
                        children: [
                          // Creator avatar placeholder
                          Container(
                            height: 28.0,
                            width: 28.0,
                            decoration: BoxDecoration(
                              color: theme.cardColor,
                              shape: BoxShape.circle,
                            ),
                            margin: const EdgeInsets.only(right: 8.0),
                          ),
                          // Creator name placeholder
                          Container(
                            height: 14.0,
                            width: 100.0,
                            color: theme.cardColor,
                          ),
                          const Spacer(),
                          // Verified badge placeholder (optional)
                          Container(
                            height: 14.0,
                            width: 14.0,
                            color: theme.cardColor,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8.0),
                      Row(
                        children: [
                          // Views placeholder
                          Container(
                            height: 14.0,
                            width: 50.0,
                            color: theme.cardColor,
                          ),
                          const SizedBox(width: 16.0),
                          // Likes placeholder
                          Container(
                            height: 14.0,
                            width: 50.0,
                            color: theme.cardColor,
                          ),
                        ],
                      ),
                    ],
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
