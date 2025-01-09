import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/SubscriptionProvider.dart';

class SubscriptionBottomSheet extends StatelessWidget {
  final double subscriptionPrice;
  final int creatorId;

  const SubscriptionBottomSheet({
    super.key,
    required this.subscriptionPrice,
    required this.creatorId,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subscriptionProvider = Provider.of<SubscriptionProvider>(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20.0),
          topRight: Radius.circular(20.0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 5,
          ),
        ],
      ),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 50,
            height: 5,
            decoration: BoxDecoration(
              color: theme.colorScheme.onSurface.withOpacity(0.3),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            "Choose Your Plan",
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 24),
          PlanOption(
            title: "Free Plan",
            price: "\$0",
            features: const [
              "Limited access to features",
              "Basic support",
            ],
            isPremium: false,
            onPressed: () async {
              final success = await subscriptionProvider.subscribe(
                  creatorId, SubscriptionType.free);
              print('Free subscription successful: $success');
              if (success && context.mounted) {
                Navigator.pop(context, true);
              }
            },
          ),
          const SizedBox(height: 16),
          PlanOption(
            title: "Premium Plan",
            price: '\$${subscriptionPrice.toStringAsFixed(2)}/month',
            features: const [
              "Unlimited access to all features",
              "Priority support",
              "Exclusive content",
            ],
            isPremium: true,
            onPressed: () async {
              final success = await subscriptionProvider.subscribe(
                  creatorId, SubscriptionType.paid);
              if (success && context.mounted) {
                Navigator.pop(context, true);
              }
            },
          ),
        ],
      ),
    );
  }
}

class PlanOption extends StatelessWidget {
  final String title;
  final String price;
  final List<String> features;
  final bool isPremium;
  final VoidCallback onPressed;

  const PlanOption({
    super.key,
    required this.title,
    required this.price,
    required this.features,
    required this.onPressed,
    this.isPremium = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: isPremium
            ? theme.colorScheme.primary.withOpacity(0.1)
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(15),
        border: isPremium
            ? Border.all(color: theme.colorScheme.primary, width: 2)
            : null,
        boxShadow: isPremium
            ? [
                BoxShadow(
                  color: theme.colorScheme.primary.withOpacity(0.2),
                  blurRadius: 10,
                  spreadRadius: 5,
                ),
              ]
            : [],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: isPremium
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            price,
            style: theme.textTheme.titleLarge?.copyWith(
              color: isPremium
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          ...features.map((feature) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2.0),
                child: Row(
                  children: [
                    Icon(Icons.check,
                        color: isPremium
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurface,
                        size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        feature,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isPremium
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              foregroundColor:
                  isPremium ? Colors.white : theme.colorScheme.onSurface,
              backgroundColor: isPremium
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface.withOpacity(0.1),
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              elevation: 0,
            ),
            child: Text(
              isPremium ? "Subscribe Now" : "Continue with Free",
              style: theme.textTheme.labelLarge?.copyWith(
                color: isPremium ? Colors.white : theme.colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
