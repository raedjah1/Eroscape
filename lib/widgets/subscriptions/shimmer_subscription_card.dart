import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class ShimmerSubscriptionCard extends StatelessWidget {
  const ShimmerSubscriptionCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Shimmer.fromColors(
      baseColor: theme.cardColor.withValues(),
      highlightColor: theme.cardColor.withValues(),
      child: Container(
        margin: const EdgeInsets.all(8.0),
        decoration: BoxDecoration(
          borderRadius:
              BorderRadius.circular(20), // Matching the card's border radius
          color: theme.cardColor, // Match the shimmer base color
        ),
        child: Padding(
          padding: const EdgeInsets.all(
              12.0), // Matching padding for a consistent look
          child: Row(
            children: [
              // Circular Avatar Placeholder
              Container(
                width: 64, // 2 * radius (32) to match the actual avatar size
                height: 64,
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 16), // Consistent spacing
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Username placeholder
                    Container(
                      height: 16.0,
                      width: 150.0,
                      color: theme.cardColor,
                      margin: const EdgeInsets.only(bottom: 8.0),
                    ),
                    // Subscription price placeholder
                    Container(
                      height: 14.0,
                      width: 100.0,
                      color: theme.cardColor,
                      margin: const EdgeInsets.only(bottom: 8.0),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16), // Consistent spacing before buttons
              Column(
                children: [
                  // Upgrade/Downgrade Button Placeholder
                  Container(
                    height: 36.0,
                    width: 100.0,
                    color: theme.cardColor,
                    margin: const EdgeInsets.only(bottom: 8.0),
                  ),
                  // Unsubscribe Button Placeholder
                  Container(
                    height: 36.0,
                    width: 100.0,
                    color: theme.cardColor,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
