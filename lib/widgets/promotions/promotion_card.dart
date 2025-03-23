import 'package:flutter/material.dart';
import 'package:pov/models/promotion.dart';

class PromotionCard extends StatelessWidget {
  final Promotion promotion;
  final bool isCompact;
  final VoidCallback? onSubscribe;

  const PromotionCard({
    super.key,
    required this.promotion,
    this.isCompact = false,
    this.onSubscribe,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.colorScheme.primary.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(
            promotion.type == PromotionType.discount ? Icons.discount : Icons.card_giftcard,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  promotion.type == PromotionType.discount
                      ? '${promotion.amount.round()}% OFF'
                      : '${promotion.amount.round()} Days Free',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Valid until ${promotion.endDate.toLocal().toString().split(' ')[0]}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
                if (promotion.redemptionLimit.value != -1)
                  Text(
                    '${promotion.redemptionCount}/${promotion.redemptionLimit.value} used',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
} 