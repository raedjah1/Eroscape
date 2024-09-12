import 'package:flutter/material.dart';

class SubscribeButton extends StatelessWidget {
  final VoidCallback onSubscribe;

  const SubscribeButton({Key? key, required this.onSubscribe}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: OutlinedButton(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            backgroundColor: Colors.transparent,
            builder: (BuildContext context) {
              return SubscriptionBottomSheet(
                onConfirmSubscription: (isSubscribed) {
                  if (isSubscribed) {
                    print('Subscribed');
                  }
                  onSubscribe();
                },
              );
            },
          );
        },
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: primaryColor, width: 2),
          minimumSize: const Size(160, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.subscriptions, color: primaryColor, size: 20.0),
            const SizedBox(width: 8),
            Text(
              'SUBSCRIBE',
              style: theme.textTheme.labelMedium?.copyWith(
                color: primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SubscriptionBottomSheet extends StatelessWidget {
  final ValueChanged<bool> onConfirmSubscription;

  const SubscriptionBottomSheet({Key? key, required this.onConfirmSubscription}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20.0),
          topRight: Radius.circular(20.0),
        ),
      ),
      padding: const EdgeInsets.all(16.0),
      child: SingleChildScrollView(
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
              features: [
                "Limited access to features",
                "Basic support",
              ],
              isPremium: false,
              onSelected: () {
                onConfirmSubscription(false);
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 16),
            PlanOption(
              title: "Premium Plan",
              price: "\$9.99/month",  // Replace this with dynamic pricing if necessary
              features: [
                "Unlimited access to all features",
                "Priority support",
                "Exclusive content",
              ],
              isPremium: true,
              onSelected: () {
                onConfirmSubscription(true);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class PlanOption extends StatelessWidget {
  final String title;
  final String price;
  final List<String> features;
  final bool isPremium;
  final VoidCallback onSelected;

  const PlanOption({
    Key? key,
    required this.title,
    required this.price,
    required this.features,
    this.isPremium = false,
    required this.onSelected,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: isPremium ? theme.colorScheme.primary.withOpacity(0.1) : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(15),
        border: isPremium ? Border.all(color: theme.colorScheme.primary, width: 2) : null,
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
              color: isPremium ? theme.colorScheme.primary : theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            price,
            style: theme.textTheme.titleLarge?.copyWith(
              color: isPremium ? theme.colorScheme.primary : theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          ...features.map((feature) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 2.0),
            child: Row(
              children: [
                Icon(
                  Icons.check,
                  color: isPremium ? theme.colorScheme.primary : theme.colorScheme.onSurface,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    feature,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isPremium ? theme.colorScheme.primary : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          )),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onSelected,
            style: ElevatedButton.styleFrom(
              foregroundColor: isPremium ? Colors.white : theme.colorScheme.onSurface,
              backgroundColor: isPremium ? theme.colorScheme.primary : theme.colorScheme.onSurface.withOpacity(0.1),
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

