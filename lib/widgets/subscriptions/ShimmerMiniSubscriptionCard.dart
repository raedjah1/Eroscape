import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class ShimmerMiniSubscriptionCard extends StatelessWidget {
  const ShimmerMiniSubscriptionCard({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Shimmer.fromColors(
      baseColor: theme.cardColor.withOpacity(0.5),
      highlightColor: theme.cardColor.withOpacity(0.3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Circular avatar placeholder
          Container(
            width: 70.0,
            height: 70.0,
            decoration: BoxDecoration(
              color: theme.cardColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(height: 8.0),
          // Circular unsubscribe button placeholder
          Container(
            width: 24.0,
            height: 24.0,
            decoration: BoxDecoration(
              color: theme.cardColor,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }
}
