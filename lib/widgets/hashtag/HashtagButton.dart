import 'package:flutter/material.dart';

class HashtagButton extends StatelessWidget {
  final String hashtag;
  final VoidCallback onPressed;
  final Color color;

  const HashtagButton({
    Key? key,
    required this.hashtag,
    required this.onPressed,
    required this.color,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Theme.of(context)
                .colorScheme
                .primary
                .withOpacity(0.2), // Add a border
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
              spreadRadius: 0.2,
              blurRadius: 0.2,
            ),
          ],
        ),
        child: Text(
          '#$hashtag',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface, // Use a contrasting color for text
                fontWeight: FontWeight.bold,
              ),
        ),
      ),
    );
  }
}
