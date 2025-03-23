import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:pov/models/subscription.dart';
import 'package:pov/themes/app_fonts.dart';

class SubscriptionCard extends StatelessWidget {
  final Subscription subscription;

  const SubscriptionCard({super.key, required this.subscription});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final isFreeSubscription = subscription.creator.subscriptionPrice == 0;

    return Card(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundImage:
                      CachedNetworkImageProvider(subscription.creator.profilePicUrl ?? ''),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              subscription.creator.username ?? '',
                              style: textTheme.titleMedium?.copyWith(
                                color: theme.colorScheme.onSurface,
                                fontFamily: 'GilroyBold',
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (subscription.creator.isVerified)
                            Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: Icon(Icons.verified,
                                  color: theme.colorScheme.primary, size: 16),
                            ),
                        ],
                      ),
                      Text(
                        isFreeSubscription
                            ? 'Free Subscription'
                            : '\$${subscription.creator.subscriptionPrice.toStringAsFixed(2)} per month',
                        style: textTheme.bodyMedium?.copyWith(
                          color: isFreeSubscription
                              ? theme.colorScheme.primary
                              : theme.colorScheme.tertiary,
                          fontFamily: 'GilroyBold',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      // TODO: Implement upgrade/downgrade logic
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isFreeSubscription
                          ? theme.colorScheme.primary
                          : theme.colorScheme.secondary,
                      foregroundColor: theme.colorScheme.onPrimary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                    ),
                    child: Text(
                      isFreeSubscription ? 'Upgrade' : 'Downgrade',
                      style: textTheme.labelMedium?.copyWith(
                        fontFamily: AppFonts.gilroySemiBold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      // TODO: Implement unsubscribe logic
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.error,
                      foregroundColor: theme.colorScheme.onError,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                    ),
                    child: Text(
                      'Unsubscribe',
                      style: textTheme.labelMedium?.copyWith(
                        fontFamily: AppFonts.gilroySemiBold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
