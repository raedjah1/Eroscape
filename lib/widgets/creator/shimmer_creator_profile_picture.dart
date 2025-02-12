import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class ShimmerCreatorProfilePicture extends StatelessWidget {
  const ShimmerCreatorProfilePicture({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: theme.colorScheme.surface,
          width: 4,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 15,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Shimmer.fromColors(
        baseColor: theme.colorScheme.surfaceVariant,
        highlightColor: theme.colorScheme.onSurface.withOpacity(0.2),
        child: CircleAvatar(
          radius: 50,
          backgroundColor: theme.colorScheme.surfaceVariant,
        ),
      ),
    );
  }
}
