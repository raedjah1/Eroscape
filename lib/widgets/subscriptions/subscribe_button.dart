import 'package:flutter/material.dart';
import 'package:pov/providers/SubscriptionProvider.dart';

class SubscribeButton extends StatelessWidget {
  final VoidCallback onSubscribe;
  final bool isSubscribed;
  final double subscriptionPrice;
  final bool isLoading;
  final bool isFreePlan;

  const SubscribeButton({
    super.key, 
    required this.onSubscribe,
    required this.isSubscribed,
    required this.subscriptionPrice,
    required this.isFreePlan,
    this.isLoading = false,
  });

  Future<bool> _showSubscriptionConfirmation(BuildContext context) async {
    final theme = Theme.of(context);
    
    return await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            isFreePlan ? 'Upgrade Subscription' : 'Confirm Subscription',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isFreePlan 
                  ? 'You are about to upgrade your subscription to premium for'
                  : 'You are about to subscribe for',
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 8),
              Text(
                '\$${subscriptionPrice.toStringAsFixed(2)}/month',
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Would you like to proceed?',
                style: theme.textTheme.bodyLarge,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Cancel',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
              ),
              child: Text(isFreePlan ? 'Upgrade' : 'Subscribe'),
            ),
          ],
        );
      },
    ) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;
    final buttonColor = isSubscribed ? theme.colorScheme.error : primaryColor;

    if (isSubscribed) {
      // Show both unsubscribe and upgrade buttons
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 16.0),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 16,
          runSpacing: 16,
          children: [
            SizedBox(
              width: 140,
              child: OutlinedButton(
                onPressed: isLoading ? null : () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (BuildContext context) {
                      return AlertDialog(
                        title: Text(
                          'Confirm Unsubscribe',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        content: const Text(
                          'Are you sure you want to unsubscribe?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(true),
                            style: TextButton.styleFrom(
                              foregroundColor: theme.colorScheme.error,
                            ),
                            child: const Text('Unsubscribe'),
                          ),
                        ],
                      );
                    },
                  ) ?? false;

                  if (confirmed) {
                    onSubscribe();
                  }
                },
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: isLoading ? buttonColor.withOpacity(0.5) : buttonColor, width: 2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isLoading)
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(buttonColor),
                        ),
                      )
                    else
                      Icon(Icons.close, color: buttonColor, size: 20.0),
                    const SizedBox(width: 8),
                    Text(
                      'CANCEL',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: isLoading ? buttonColor.withOpacity(0.5) : buttonColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 140,
              child: ElevatedButton(
                onPressed: isLoading ? null : () async {
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: Colors.transparent,
                    builder: (BuildContext context) {
                      return SubscriptionBottomSheet(
                        subscriptionPrice: subscriptionPrice,
                        showFreeOption: false,
                        onConfirmSubscription: (confirmed) {
                          if (confirmed) {
                            onSubscribe();
                          }
                          Navigator.pop(context);
                        },
                      );
                    },
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFD700), // Gold color
                  foregroundColor: Colors.black87,
                  elevation: 2,
                  shadowColor: const Color(0xFFFFD700).withOpacity(0.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.workspace_premium, size: 20.0),
                    const SizedBox(width: 8),
                    const Text(
                      'PREMIUM',
                      style: TextStyle(
                        color: Colors.black87,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Regular subscribe/unsubscribe button
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: OutlinedButton(
        onPressed: isLoading ? null : () async {
          if (!isSubscribed) {
            showModalBottomSheet(
              context: context,
              backgroundColor: Colors.transparent,
              builder: (BuildContext context) {
                return SubscriptionBottomSheet(
                  subscriptionPrice: subscriptionPrice,
                  onConfirmSubscription: (confirmed) {
                    if (confirmed) {
                      onSubscribe();
                    }
                    Navigator.pop(context);
                  },
                );
              },
            );
          } else {
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (BuildContext context) {
                return AlertDialog(
                  title: Text(
                    'Confirm Unsubscribe',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  content: const Text(
                    'Are you sure you want to unsubscribe?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: TextButton.styleFrom(
                        foregroundColor: theme.colorScheme.error,
                      ),
                      child: const Text('Unsubscribe'),
                    ),
                  ],
                );
              },
            ) ?? false;

            if (confirmed) {
              onSubscribe();
            }
          }
        },
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: isLoading ? buttonColor.withOpacity(0.5) : buttonColor, width: 2),
          minimumSize: const Size(160, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading)
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(buttonColor),
                ),
              )
            else
              Icon(
                isSubscribed ? Icons.cancel : Icons.subscriptions,
                color: buttonColor,
                size: 20.0
              ),
            const SizedBox(width: 8),
            Text(
              isLoading 
                ? (isSubscribed ? 'UNSUBSCRIBING...' : 'SUBSCRIBING...')
                : (isSubscribed ? 'UNSUBSCRIBE' : 'SUBSCRIBE'),
              style: theme.textTheme.labelMedium?.copyWith(
                color: isLoading ? buttonColor.withOpacity(0.5) : buttonColor,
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
  final double subscriptionPrice;
  final Function(bool) onConfirmSubscription;
  final bool showFreeOption;

  const SubscriptionBottomSheet({
    super.key,
    required this.subscriptionPrice,
    required this.onConfirmSubscription,
    this.showFreeOption = true,
  });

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
              showFreeOption ? "Choose Your Plan" : "Premium Plan",
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 24),
            if (showFreeOption) ...[
              PlanOption(
                title: "Free Plan",
                price: "\$0",
                features: const [
                  "Limited access to features",
                  "Basic support",
                ],
                isPremium: false,
                onSelected: () => onConfirmSubscription(false),
              ),
              const SizedBox(height: 16),
            ],
            PlanOption(
              title: "Premium Plan",
              price: "\$${subscriptionPrice.toStringAsFixed(2)}/month",
              features: const [
                "Unlimited access to all features",
                "Priority support",
                "Exclusive content",
              ],
              isPremium: true,
              onSelected: () => onConfirmSubscription(true),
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
    super.key,
    required this.title,
    required this.price,
    required this.features,
    this.isPremium = false,
    required this.onSelected,
  });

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

