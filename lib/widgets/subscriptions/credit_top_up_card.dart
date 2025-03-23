import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class CreditTopUpCard extends StatelessWidget {
  final int credits;
  final double price;
  final VoidCallback onTap;
  final bool isSelected;
  final bool isDisabled;

  const CreditTopUpCard({
    super.key,
    required this.credits,
    required this.price,
    required this.onTap,
    this.isSelected = false,
    this.isDisabled = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: isDisabled 
              ? theme.colorScheme.surfaceVariant.withOpacity(0.5)
              : (isSelected ? theme.colorScheme.primary.withOpacity(0.1) : theme.colorScheme.surface),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDisabled
                ? theme.colorScheme.outline.withOpacity(0.3)
                : (isSelected ? theme.colorScheme.primary : theme.colorScheme.outline),
            width: isSelected ? 2 : 1,
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SvgPicture.asset(
                      'assets/icons/pov_coin.svg',
                      width: 20,
                      height: 20,
                      colorFilter: isDisabled 
                          ? ColorFilter.mode(theme.colorScheme.onSurface.withOpacity(0.4), BlendMode.srcIn) 
                          : null,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      credits.toString(),
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: isDisabled 
                            ? theme.colorScheme.onSurface.withOpacity(0.4) 
                            : theme.colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '\$${price.toStringAsFixed(2)}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isDisabled 
                        ? theme.colorScheme.primary.withOpacity(0.4) 
                        : theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
