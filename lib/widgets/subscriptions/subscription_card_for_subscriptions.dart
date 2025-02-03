import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:pov/models/subscription.dart';

import '../../models/creator.dart';
class SubscriptionCardForSubscriptions extends StatelessWidget {
  final Creator creator;  // Change to Creator
  final VoidCallback onUpgradeOrDowngrade;
  final VoidCallback onUnsubscribe;

  const SubscriptionCardForSubscriptions({
    super.key,
    required this.creator,  // Change to Creator
    required this.onUpgradeOrDowngrade,
    required this.onUnsubscribe,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20.0), // Custom shape for subscription card
      ),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundImage: CachedNetworkImageProvider(
                    creator.profilePicUrl ?? 'assets/images/default_avatar.png', // Fallback to default image
                  ),
                  radius: 30.0,
                  onBackgroundImageError: (error, stackTrace) =>
                  const AssetImage('assets/images/default_avatar.png'),
                ),
                const SizedBox(width: 12.0),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        creator.username ?? 'Unknown Creator',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4.0),
                      Row(
                        children: [
                          if (creator.isVerified)
                            Icon(
                              Icons.verified,
                              color: theme.colorScheme.primary,
                              size: 16.0,
                            ),
                          const SizedBox(width: 4.0),
                          Text(
                            _formatSubscribers(creator.subscribers),
                            style: textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface.withOpacity(0.6),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4.0),
            _buildSubscriptionPricing(theme),
            const SizedBox(height: 8.0),
            _buildActionButtons(context, theme),
          ],
        ),
      ),
    );
  }

  String _formatSubscribers(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}k';
    } else {
      return '$count';
    }
  }

  Widget _buildSubscriptionPricing(ThemeData theme) {
    final isFree = creator.subscriptionPrice == 0.0;
    return Text(
      isFree
          ? 'Free Subscription'
          : '\$${creator.subscriptionPrice.toStringAsFixed(2) ?? '0.00'} per month',
      style: TextStyle(
        fontSize: 14.0,
        fontWeight: FontWeight.bold,
        color: isFree ? theme.colorScheme.primary : theme.colorScheme.secondary,
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton(
          onPressed: onUpgradeOrDowngrade,
          style: OutlinedButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(25.0), // Pill shape button
            ),
            side: BorderSide(
                color: creator.subscriptionPrice == 0.0
                    ? theme.colorScheme.primary
                    : theme.colorScheme.secondary),
          ),
          child: Text(
            creator.subscriptionPrice == 0.0 ? 'Upgrade' : 'Downgrade',
            style: TextStyle(
                color: creator.subscriptionPrice == 0.0
                    ? theme.colorScheme.primary
                    : theme.colorScheme.secondary),
          ),
        ),
        const SizedBox(height: 8.0),
        TextButton(
          onPressed: onUnsubscribe,
          style: TextButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(25.0),
            ),
          ),
          child: const Text(
            'Unsubscribe',
            style: TextStyle(color: Colors.white),
          ),
        ),
      ],
    );
  }
}
