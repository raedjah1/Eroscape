import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class ShimmerCreatorCard extends StatelessWidget {
  const ShimmerCreatorCard({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Shimmer.fromColors(
      baseColor: theme.cardColor.withOpacity(0.5),
      highlightColor: theme.cardColor.withOpacity(0.3),
      child: SizedBox(
        width: 180, // Width adjusted to match the design
        child: Container(
          margin: const EdgeInsets.all(8.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.0),
            color: theme.cardColor, // Match the shimmer base color
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Cover Image Placeholder
                Container(
                  height: 100.0,
                  width: double.infinity,
                  color: theme.cardColor,
                ),
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Creator name placeholder
                      Container(
                        height: 16.0,
                        width: 120.0,
                        color: theme.cardColor,
                        margin: const EdgeInsets.only(bottom: 8.0),
                      ),
                      // Subscriber count placeholder
                      Container(
                        height: 14.0,
                        width: 80.0,
                        color: theme.cardColor,
                        margin: const EdgeInsets.only(bottom: 8.0),
                      ),
                      // Subscribe button placeholder
                      Container(
                        height: 30.0,
                        width: double.infinity,
                        color: theme.cardColor,
                        margin: const EdgeInsets.only(top: 8.0),
                        // To simulate the button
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
