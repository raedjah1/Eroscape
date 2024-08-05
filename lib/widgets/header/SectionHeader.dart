// SectionHeader (with see more):
//
// Purpose: A header for different sections within a screen, with an optional "See more" button to view more content.
// Features:
// Section title.
// "See more" button aligned to the right.
// Customizable style and action for the "See more" button.

import 'package:flutter/material.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback onSeeMore;
  final bool showSeeMore;

  const SectionHeader({
    super.key,
    required this.title,
    required this.onSeeMore,
    this.showSeeMore = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          if (showSeeMore)
            TextButton(
              onPressed: onSeeMore,
              child: Text(
                'See more',
                style: TextStyle(color: Theme.of(context).colorScheme.primary),
              ),
            ),
        ],
      ),
    );
  }
}
