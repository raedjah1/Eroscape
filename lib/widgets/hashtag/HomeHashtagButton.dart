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
    this.paddingVertical = 6.0,
    this.paddingHorizontal = 12.0,
    this.borderRadius = 20.0,
    this.shadowBlurRadius = 0.2,
    this.shadowSpreadRadius = 0.2,
    this.shadowOffset = const Offset(0, 0),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final backgroundColor =
        isSelected ? theme.colorScheme.primary : theme.colorScheme.surface;
    final textColor =
        isSelected ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface;

    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: paddingHorizontal,
          vertical: paddingVertical,
        ),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(
            color: theme.colorScheme.primary.withOpacity(0.2),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.primary.withOpacity(0.2),
              spreadRadius: shadowSpreadRadius,
              blurRadius: shadowBlurRadius,
              offset: shadowOffset,
            ),
          ],
        ),
        child: Text(
          '#$hashtag',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: textColor,
            fontWeight: FontWeight.bold,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
