import 'package:flutter/material.dart';
import 'package:flutter_bounceable/flutter_bounceable.dart';
import 'package:flutter_svg/flutter_svg.dart';

class CreatorSocialItem extends StatelessWidget {
  final String icon;
  final String text;
  final VoidCallback onTap;
  final double borderRadius;
  final Color? backgroundColor;
  final Color? textColor;

  const CreatorSocialItem({
    super.key,
    required this.icon,
    required this.text,
    required this.onTap,
    this.borderRadius = 53,
    this.backgroundColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final defaultBackgroundColor = theme.colorScheme.surface;
    final defaultTextColor = theme.colorScheme.onSurface;

    return Bounceable(
      scaleFactor: 0.8,
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          color: backgroundColor ?? defaultBackgroundColor,
          boxShadow: [
            BoxShadow(
              color: theme.shadowColor.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 32),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SvgPicture.asset(
                icon,
                width: 24,
                height: 24,
                color: textColor ?? defaultTextColor,
              ),
              const SizedBox(width: 10),
              Text(
                text,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: textColor ?? defaultTextColor
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}