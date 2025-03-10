import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:pov/themes/constants.dart';

class ShimmerCreatorProfilePicture extends StatelessWidget {
  const ShimmerCreatorProfilePicture({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: theme.colorScheme.surface.withOpacity(0.7),
          width: 1.5,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.colorScheme.surface.withOpacity(0.4),
            theme.colorScheme.surface.withOpacity(0.1),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 10,
            spreadRadius: 0.5,
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(1), // Minimal padding for subtle glow effect
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              primaryColorLight.withOpacity(0.15),
              Colors.transparent,
            ],
          ),
        ),
        child: Shimmer.fromColors(
          baseColor: theme.colorScheme.surfaceVariant,
          highlightColor: theme.colorScheme.onSurface.withOpacity(0.2),
          child: CircleAvatar(
            radius: 50,
            backgroundColor: theme.colorScheme.surfaceVariant,
          ),
        ),
      ),
    );
  }
}

