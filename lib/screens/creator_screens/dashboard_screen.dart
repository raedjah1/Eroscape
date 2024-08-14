import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/widgets/analytics/dashboard_analytics_card.dart';
import 'package:pov/widgets/creator/collab_invite_card.dart';
import 'package:pov/widgets/creator/creator_info_item.dart';
import 'package:pov/themes/app_fonts.dart';

class DashboardScreen extends StatelessWidget {
  final Creator currentCreator = Creator(
    pk: 1,
    username: "Mothuso Malunga",
    profilePicUrl: "https://example.com/profile_pic.jpg",
    bio: "A professional DESIGNER/DEVELOPER with over 3 years of experience.",
    subscriptionPrice: 9.99,
    subscribers: 1000,
    isVerified: true,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLatestAnalytics(),
              const SizedBox(height: 24),
              _buildInviteCard(theme),
              const SizedBox(height: 16),
              _buildActivePromotion(theme),
              const SizedBox(height: 24),
              _buildCollabInvites(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCreatorCard(ThemeData theme) {
    return Card(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Expanded(
              child: CreatorInfoItem(creator: currentCreator),
            ),
            SizedBox(
              width: 120,
              child: ElevatedButton(
                onPressed: () {
                  // Handle Go Live button tap
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF9CCC65),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                ),
                child: Text(
                  'Go Live',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontFamily: AppFonts.gilroySemiBold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInviteCard(ThemeData theme) {
    return Card(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundImage: AssetImage('assets/images/raed_jah.jpg'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Invite from Raed Jah',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontFamily: AppFonts.gilroyBold,
                    ),
                  ),
                  Text(
                    'POV Live',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                      fontFamily: AppFonts.gilroyRegular,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 120,
              child: ElevatedButton(
                onPressed: () {
                  // Handle Join button tap
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                ),
                child: Text(
                  'Join',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontFamily: AppFonts.gilroySemiBold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivePromotion(ThemeData theme) {
    return Card(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Active: 50% Off Premium',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontFamily: AppFonts.gilroyBold,
                    ),
                  ),
                  Text(
                    'Expiry Date: 1/2/2024',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                      fontFamily: AppFonts.gilroyRegular,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 120,
              child: ElevatedButton(
                onPressed: () {
                  // Handle Cancel button tap
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                ),
                child: Text(
                  'Cancel',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontFamily: AppFonts.gilroySemiBold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLatestAnalytics() {
    return DashboardAnalyticsCard(
      items: [
        const DashboardAnalyticsItem(label: 'POV Views:', value: '1800'),
        const DashboardAnalyticsItem(label: 'New Subscriptions', value: '1600'),
        const DashboardAnalyticsItem(
            label: 'Total Revenue Earned:', value: '\$1600', isCurrency: true),
      ],
      timeRanges: ['Last 30 days', 'Last 7 days', 'Today'],
      onTimeRangeChanged: (String newRange) {
        // Handle time range change
      },
    );
  }

  Widget _buildCollabInvites() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Collab Invites',
              style: TextStyle(
                  color: Colors.white,
                  fontFamily: AppFonts.gilroyBold,
                  fontSize: 18),
            ),
            TextButton(
              onPressed: () {
                // Handle See more button tap
              },
              child: const Text(
                'See more',
                style: TextStyle(
                    color: Colors.green, fontFamily: AppFonts.gilroyMedium),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        CollabInviteCard(
          imageUrl: 'https://images.pexels.com/photos/1190298/pexels-photo-1190298.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=2',
          date: 'FRI, MAY 24',
          time: '8:00',
          title: 'Coachella After Party',
          description:
              'Lorem ipsum dolor sit amet, consectetur adipiscing elit...',
          host: currentCreator,
          onAccept: () {
            // Handle accept
          },
          onDecline: () {
            // Handle decline
          },
        ),
      ],
    );
  }
}
