import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class ShimmerCreatorCoverImage extends StatelessWidget {
  const ShimmerCreatorCoverImage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      height: 196.0,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20.0),
        child: Shimmer.fromColors(
          baseColor: theme.colorScheme.surfaceVariant,
          highlightColor: theme.colorScheme.onSurface.withOpacity(0.2),
          child: Container(
            color: theme.colorScheme.surfaceVariant,
          ),
        ),
      ),
    );
  }
}
