import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class ShimmerEventCard extends StatelessWidget {
  const ShimmerEventCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context); // Access the theme for consistency

    return Shimmer.fromColors(
      baseColor:
          theme.cardColor.withValues(), // Match the event card background
      highlightColor: theme.cardColor.withValues(),
      child: SizedBox(
        width: 356, // Fixed width for horizontal list
        child: Card(
          margin: const EdgeInsets.all(8.0),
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
                  height: 90.0, // Placeholder for the image
                  width: double.infinity,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(6.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      color: theme.cardColor,
                      height: 16.0,
                      width: 100.0, // Placeholder for the title
                      margin: const EdgeInsets.only(bottom: 4.0),
                    ),
                    Container(
                      color: theme.cardColor,
                      height: 14.0,
                      width: 80.0, // Placeholder for the date
                    ),
                    const SizedBox(height: 6.0),
                    Container(
                      color: theme.cardColor,
                      height: 14.0,
                      width: 60.0, // Placeholder for tags or icons
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
