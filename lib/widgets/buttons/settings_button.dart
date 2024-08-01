import 'package:flutter/material.dart';
import 'package:flutter_bounceable/flutter_bounceable.dart';
import 'package:flutter_svg/flutter_svg.dart';

class SettingsButton extends StatelessWidget {
  final SvgPicture? icon;
  final String text;
  final Color? backgroundColor;
  final VoidCallback onTap;

  const SettingsButton({
    super.key,
    this.icon,
    required this.text,
    this.backgroundColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Bounceable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        height: 64,
        decoration: BoxDecoration(
          color: backgroundColor ?? theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: theme.shadowColor.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              icon!,
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Text(
                text,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: backgroundColor != null
                      ? theme.colorScheme.onPrimary
                      : theme.colorScheme.onSurface
                ),
              ),
            ),
            SvgPicture.asset(
                      'assets/icons/arrow_right.svg',
                      color: Colors.white,
                      width: 32,
                      height: 28,
                    ),
          ],
        ),
      ),
    );
  }
}