import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:pov/models/payment_method.dart';

class PaymentItem extends StatelessWidget {
  final PaymentMethod paymentMethod;
  final VoidCallback onDelete;

  const PaymentItem({
    super.key,
    required this.paymentMethod,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: paymentMethod.isSelected 
            ? theme.colorScheme.primary 
            : null,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(8), 
          topRight: Radius.circular(8)),
      ),
      child: Row(
        children: [
          Icon(
            paymentMethod.cardIcon, 
            color: paymentMethod.isSelected 
                ? theme.colorScheme.onPrimary 
                : theme.colorScheme.onSurface,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '•••• ${paymentMethod.lastFourDigits}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: paymentMethod.isSelected 
                        ? theme.colorScheme.onPrimary 
                        : theme.colorScheme.onSurface
                  ),
                ),
                Text(
                  paymentMethod.name,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: (paymentMethod.isSelected 
                        ? theme.colorScheme.onPrimary 
                        : theme.colorScheme.onSurface)
                        .withOpacity(0.7),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon:  SvgPicture.asset(
              'assets/icons/trash.svg',
              color: paymentMethod.isSelected 
                  ? theme.colorScheme.onPrimary 
                  : theme.colorScheme.onSurface,
              width: 24,
              height: 24,
            ),
            onPressed: onDelete,
            tooltip: 'Delete payment method',
          ),
        ],
      ),
    );
  }
}