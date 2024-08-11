import 'package:flutter/material.dart';

class PlaceholderHashtagButton extends StatelessWidget {
  final double width;
  final double height;

  const PlaceholderHashtagButton({
    super.key,
    this.width = 80,
    this.height = 35.0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
          width: 1,
        ),
      ),
    );
  }
}
