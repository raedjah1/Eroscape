import 'package:flutter/material.dart';

class HomeHashtagButton extends StatelessWidget {
  final String hashtag;
  final VoidCallback onPressed;
  final bool isSelected;
  final double paddingVertical;
  final double paddingHorizontal;
  final double borderRadius;
  final double shadowBlurRadius;
  final double shadowSpreadRadius;
  final Offset shadowOffset;

  const HomeHashtagButton({
    super.key,
    required this.hashtag,
    required this.onPressed,
    this.isSelected = false,
    this.paddingVertical = 8.0,
    this.paddingHorizontal = 16.0,
    this.borderRadius = 24.0,
    this.shadowBlurRadius = 4.0,
    this.shadowSpreadRadius = 2.0,
    this.shadowOffset = const Offset(2, 2),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final backgroundColor = isSelected
        ? theme.colorScheme.primary
        : theme.colorScheme.surface;
    final textColor = isSelected
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.onSurface;

    return GestureDetector(
      onTap: onPressed,
      onTapDown: (_) {
        // Add a visual or haptic feedback here if needed
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          horizontal: paddingHorizontal,
          vertical: paddingVertical,
        ),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
            colors: [theme.colorScheme.primary, theme.colorScheme.primary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
              : null,
          color: backgroundColor,
          borderRadius: BorderRadius.circular(borderRadius),
          border: isSelected
              ? null
              : Border.all(
            color: theme.colorScheme.primary.withOpacity(0.2),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.surface.withOpacity(0.1),
              spreadRadius: shadowSpreadRadius,
              blurRadius: shadowBlurRadius,
              offset: shadowOffset,
            ),
          ],
        ),
        child: Center(
          child: Text(
            '#$hashtag',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: textColor,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
