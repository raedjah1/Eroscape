import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:pov/themes/app_fonts.dart';

class ShimmerDashboardCard extends StatelessWidget {
  const ShimmerDashboardCard({super.key});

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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Time range selector shimmer
            Row(
              children: [
                Shimmer.fromColors(
                  baseColor: theme.colorScheme.onSurface.withOpacity(0.1),
                  highlightColor: theme.colorScheme.onSurface.withOpacity(0.2),
                  child: Container(
                    width: 120,
                    height: 32,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurface.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // Analytics items shimmer
            Column(
              children: List.generate(3, (index) => _buildShimmerItem(theme)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerItem(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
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
          Shimmer.fromColors(
            baseColor: theme.colorScheme.onSurface.withOpacity(0.1),
            highlightColor: theme.colorScheme.onSurface.withOpacity(0.2),
            child: Container(
              width: 60,
              height: 16,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }
} 