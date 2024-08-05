import 'package:flutter/material.dart';
import 'package:pov/models/payment_method.dart';
import 'package:pov/widgets/payments/payment_item.dart';

class PaymentCard extends StatelessWidget {
  final List<UserPaymentMethod> paymentMethods;
  final VoidCallback onAddPaymentMethod;
  final VoidCallback onDeletePaymentMethod;

  const PaymentCard({
    super.key,
    required this.paymentMethods,
    required this.onAddPaymentMethod,
    required this.onDeletePaymentMethod,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          ...paymentMethods.map((method) => Padding(
                padding: const EdgeInsets.all(0),
                child: PaymentItem(
                  paymentMethod: method,
                  onDelete: onDeletePaymentMethod,
                ),
              )),
          ListTile(
            leading: const Icon(Icons.add_card),
            title: Text(
              'Add Payment Method',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            subtitle: Text(
              'Add new card',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: Colors.grey),
            ),
            trailing: const Icon(Icons.add),
            onTap: onAddPaymentMethod,
          ),
        ],
      ),
    );
  }
}
