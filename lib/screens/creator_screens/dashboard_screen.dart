import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/widgets/analytics/dashboard_analytics_card.dart';
import 'package:pov/widgets/bottomsheets/addpromotion_bottomsheet.dart';
import 'package:pov/widgets/creator/collab_invite_card.dart';
import 'package:pov/widgets/creator/creator_info_item.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/ProfileProvider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _selectedTimeRange = 'Last 30 days';
  Map<String, dynamic> _analytics = {};
  List<Map<String, dynamic>> _collabInvites = [];
  List<Map<String, dynamic>> _activePromotions = [];
  bool _isLoading = true; // Add this line

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
    await Future.wait([
      _loadAnalytics(profileProvider),
      _loadCollabInvites(profileProvider),
      profileProvider.getActivePromotions(),
    ]);

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _loadAnalytics(ProfileProvider profileProvider) async {
    final analytics = await profileProvider.getAnalytics(timeSpan: 30);
    setState(() {
      _analytics = analytics;
    });
  }

  Future<void> _loadCollabInvites(ProfileProvider profileProvider) async {
    final invites = await profileProvider.getCollabInvites();
    setState(() {
      _collabInvites = invites;
    });
  }

  Future<void> _loadActivePromotions(ProfileProvider profileProvider) async {
    final promotions = await profileProvider.getActivePromotions();
    setState(() {
      _activePromotions = promotions;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      body: _isLoading
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCreatorCard(theme),
                  const SizedBox(height: 24),
                  _buildLatestAnalytics(),
                  const SizedBox(height: 24),
                  if (_collabInvites.any((invite) => invite['vision'] != null && Vision.fromJson(invite['vision']).live))
                    _buildInviteCard(theme, _collabInvites.firstWhere((invite) => invite['vision'] != null && Vision.fromJson(invite['vision']).live)),
                  const SizedBox(height: 16),
                  _buildActivePromotion(theme),
                  const SizedBox(height: 24),
                  if (_collabInvites.isNotEmpty)
                    _buildCollabInvites(),
                ],
              ),
            ),
          ),
    );
  }

  Widget _buildCreatorCard(ThemeData theme) {
    final profileProvider = Provider.of<ProfileProvider>(context);
    final currentCreator = profileProvider.creator;

    if (currentCreator == null) {
      return const SizedBox.shrink();
    }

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
          ],
        ),
      ),
    );
  }

  Widget _buildInviteCard(ThemeData theme, Map<String, dynamic> invite_data) {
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
              child: Text(
                invite_data['host_creator'][0].toUpperCase(),
                style: theme.textTheme.titleLarge,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Invite from ${invite_data['host_creator']}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontFamily: AppFonts.gilroyBold,
                    ),
                  ),
                  Text(
                    invite_data['vision'] != null ? 'Vision' : 'Event',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                      fontFamily: AppFonts.gilroyRegular,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 96,
              child: ElevatedButton(
                onPressed: () async {
                  final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
                  await profileProvider.acceptCollabInvite(invite_data['id']);
                  // Refresh invites after accepting
                  // You might want to implement a method to refresh the invites list
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                ),
                child: Text(
                  'Accept',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontFamily: AppFonts.gilroySemiBold,
                    fontSize: 16,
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
    final profileProvider = Provider.of<ProfileProvider>(context);
    final activePromotions = profileProvider.promotions;

    if (activePromotions.isEmpty) {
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
                      'No Active Promotions',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontFamily: AppFonts.gilroyBold,
                      ),
                    ),
                    Text(
                      'Add a new promotion to boost your content',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                        fontFamily: AppFonts.gilroyRegular,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16), // Added padding before button
              SizedBox(
                width: 96,
                child: ElevatedButton(
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      builder: (BuildContext context) {
                        return AddPromotionBottomSheet(
                        );
                      },
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                  ),
                  child: Text(
                    'Add',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontFamily: AppFonts.gilroySemiBold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final promotion = activePromotions.first;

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
                    promotion['promotion_type'] == 'discount'
                      ? 'Active: ${promotion['promotion_amount'].round()}% discount'
                      : 'Active: Free trial',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontFamily: AppFonts.gilroyBold,
                    ),
                  ),
                  Text(
                    'Limit ${promotion['redemption_limit']} · Until ${DateTime.parse(promotion['end_date']).toLocal().toString().split(' ')[0]}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                      fontFamily: AppFonts.gilroyRegular,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 96,
              child: ElevatedButton(
                onPressed: () async {
                  final bool? confirm = await showDialog<bool>(
                    context: context,
                    builder: (BuildContext context) {
                      return AlertDialog(
                        title: Text('Cancel Promotion'),
                        content: Text('Are you sure you want to cancel this promotion?'),
                        actions: <Widget>[
                          TextButton(
                            child: Text('No'),
                            onPressed: () => Navigator.of(context).pop(false),
                          ),
                          TextButton(
                            child: Text('Yes'),
                            onPressed: () => Navigator.of(context).pop(true),
                          ),
                        ],
                      );
                    },
                  );

                  if (confirm == true) {
                    final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
                    await profileProvider.cancelPromotion(promotion['pk']);
                    await profileProvider.getActivePromotions();
                  }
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
                    fontSize: 16,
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
        DashboardAnalyticsItem(label: 'POV Views:', value: _analytics['total_views']?.toString() ?? '0'),
        DashboardAnalyticsItem(label: 'New Subscriptions', value: _analytics['new_subscriptions']?.toString() ?? '0'),
        DashboardAnalyticsItem(
            label: 'Total Revenue Earned:', value: '\$${_analytics['total_revenue']?.toString() ?? '0'}', isCurrency: true),
      ],
      timeRanges: ['Last 30 days', 'Last 7 days', 'Today'],
      isLoading: _analytics['loading'] == true,
      onTimeRangeChanged: (String newRange) async {
        setState(() {
          _selectedTimeRange = newRange;
        });
        final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
        int timeSpan = 30;
        switch (newRange) {
          case 'Last 7 days':
            timeSpan = 7;
            break;
          case 'Today':
            timeSpan = 1;
            break;
        }
        
        // Show loading indicator on the card
        setState(() {
          _analytics = {'loading': true};
        });

        // Fetch new analytics data
        final analytics = await profileProvider.getAnalytics(timeSpan: timeSpan);
        
        // Update only the analytics data
        setState(() {
          _analytics = analytics;
        });
      },
    );
  }

  Widget _buildCollabInvites() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Collab Invites',
              style: TextStyle(
                  color: Colors.white,
                  fontFamily: AppFonts.gilroyBold,
                  fontSize: 18),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_collabInvites.isNotEmpty)
          CollabInviteCard(
            imageUrl: _collabInvites[0]['image_url'] ?? '',
            date: _collabInvites[0]['date'] ?? '',
            time: _collabInvites[0]['time'] ?? '',
            title: _collabInvites[0]['title'] ?? '',
            description: _collabInvites[0]['description'] ?? '',
            host: Creator.fromJson(_collabInvites[0]['host']),
            onAccept: () async {
              final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
              await profileProvider.acceptCollabInvite(_collabInvites[0]['id']);
              _loadCollabInvites(profileProvider);
            },
            onDecline: () async {
              final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
              await profileProvider.declineCollabInvite(_collabInvites[0]['id']);
              _loadCollabInvites(profileProvider);
            },
          ),
      ],
    );
  }
}