import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class ShimmerCreatorCard extends StatelessWidget {
  const ShimmerCreatorCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            // Avatar shimmer
            Shimmer.fromColors(
              baseColor: theme.colorScheme.onSurface.withOpacity(0.1),
              highlightColor: theme.colorScheme.onSurface.withOpacity(0.2),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurface.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Shimmer.fromColors(
                    baseColor: theme.colorScheme.onSurface.withOpacity(0.1),
                    highlightColor: theme.colorScheme.onSurface.withOpacity(0.2),
                    child: Container(
                      width: 150,
                      height: 20,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.onSurface.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Shimmer.fromColors(
                    baseColor: theme.colorScheme.onSurface.withOpacity(0.1),
                    highlightColor: theme.colorScheme.onSurface.withOpacity(0.2),
                    child: Container(
                      width: 100,
                      height: 16,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.onSurface.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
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