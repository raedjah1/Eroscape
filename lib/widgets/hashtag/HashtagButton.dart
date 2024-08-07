//This widget will display a hashtag inside a pill-shaped button.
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
        ),
        child: Text(
          '#$hashtag',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color:  Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
