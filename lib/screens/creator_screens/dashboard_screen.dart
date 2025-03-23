import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/widgets/analytics/dashboard_analytics_card.dart';
import 'package:pov/widgets/bottomsheets/addpromotion_bottomsheet.dart';
import 'package:pov/widgets/creator/collab_invite_card.dart';
import 'package:pov/widgets/creator/creator_info_item.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/widgets/visions/vision_request_list_bottomsheet.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/screens/creator/pov_screen.dart';
import 'package:pov/widgets/analytics/shimmer_dashboard_card.dart';
import 'package:pov/widgets/analytics/shimmer_creator_card.dart';
import 'package:pov/providers/EventProvider.dart';
import 'package:pov/widgets/common/localized_text.dart';
import 'package:pov/utils/app_strings.dart';
import 'dart:async';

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
  bool _isLoading = true;
  Timer? _eventTimer;
  Duration? _timeUntilEvent;
  bool _isLoadingCancel = false;

  @override
  void initState() {
    super.initState();
    _loadData().then((_) {
      _initializeTimer();
    });
  }

  void _initializeTimer() {
    final eventProvider = Provider.of<EventProvider>(context, listen: false);
    final nextEvent = eventProvider.nextHourEvent;
    
    if (nextEvent != null) {
      final now = DateTime.now();
      // Convert UTC time to local time
      final eventTime = nextEvent.startTime.toLocal();
      setState(() {
        _timeUntilEvent = eventTime.difference(now);
      });
    }
    _startEventTimer();
  }

  void _startEventTimer() {
    _eventTimer?.cancel();
    _eventTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      
      final eventProvider = Provider.of<EventProvider>(context, listen: false);
      final nextEvent = eventProvider.nextHourEvent;
      
      if (nextEvent != null) {
        final now = DateTime.now();
        // Convert UTC time to local time
        final eventTime = nextEvent.startTime.toLocal();
        setState(() {
          _timeUntilEvent = eventTime.difference(now);
        });
      }
    });
  }

  @override
  void dispose() {
    _eventTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    final profileProvider =
        Provider.of<ProfileProvider>(context, listen: false);
    final eventProvider =
        Provider.of<EventProvider>(context, listen: false);
        
    await Future.wait([
      _loadAnalytics(profileProvider),
      _loadCollabInvites(profileProvider),
      profileProvider.getActivePromotions(),
      _checkLatestLiveVision(profileProvider),
      eventProvider.fetchNextHourEvent(),
    ]);

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _loadAnalytics(ProfileProvider profileProvider) async {
    final analytics = await profileProvider.getAnalyticsOverview(timeSpan: 30);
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

  Future<void> _checkLatestLiveVision(ProfileProvider profileProvider) async {
    if (profileProvider.creator != null) {
      final visionProvider = Provider.of<VisionProvider>(context, listen: false);
      await visionProvider.getLatestLiveVision(profileProvider.creator!.pk);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: RefreshIndicator(
        color: theme.colorScheme.primary,
        backgroundColor: theme.colorScheme.surface,
        onRefresh: _loadData,
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildCreatorCard(theme),
                const SizedBox(height: 16),
                // _buildLatestLiveVisionCard(theme),
                _buildUpcomingEventCard(theme),
                const SizedBox(height: 16),
                _buildLatestAnalytics(),
                const SizedBox(height: 16),
                _buildVisionRequestsCard(),
                const SizedBox(height: 16),
                if (_collabInvites.any((invite) =>
                    invite['vision'] != null &&
                    Vision.fromJson(invite['vision']).live))
                  Column(
                    children: [
                      _buildInviteCard(
                          theme,
                          _collabInvites.firstWhere((invite) =>
                              invite['vision'] != null &&
                              Vision.fromJson(invite['vision']).live)),
                      const SizedBox(height: 16),
                    ],
                  ),
                _buildActivePromotion(theme),
                const SizedBox(height: 16),
                if (_collabInvites.isNotEmpty) _buildCollabInvites(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCreatorCard(ThemeData theme) {
    final profileProvider = Provider.of<ProfileProvider>(context);
    final currentCreator = profileProvider.creator;

    if (_isLoading) {
      return const ShimmerCreatorCard();
    }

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

  Widget _buildInviteCard(ThemeData theme, Map<String, dynamic> inviteData) {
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
              backgroundColor: theme.colorScheme.primary,
              child: Text(
                inviteData['host_creator'][0].toUpperCase(),
                style: theme.textTheme.titleLarge
                    ?.copyWith(color: theme.colorScheme.onPrimary),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Invite from ${inviteData['host_creator']}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontFamily: AppFonts.gilroyBold,
                    ),
                  ),
                  Text(
                    inviteData['vision'] != null ? 'Vision' : 'Event',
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
                  final profileProvider =
                      Provider.of<ProfileProvider>(context, listen: false);
                  await profileProvider.acceptCollabInvite(inviteData['id']);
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
                    LocalizedText(
                      'No Active Promotions',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontFamily: AppFonts.gilroyBold,
                      ),
                    ),
                    LocalizedText(
                      'Add a new promotion to boost your content',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                        fontFamily: AppFonts.gilroyRegular,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(
                width: 96,
                child: ElevatedButton(
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      useSafeArea: true,
                      builder: (BuildContext context) {
                        return Padding(
                          padding: EdgeInsets.only(
                              bottom: MediaQuery.of(context).viewInsets.bottom),
                          child: const AddPromotionBottomSheet(),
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
                  child: LocalizedText(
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
                    'Limit: ${promotion['redemption_limit'] == null ? 'Unlimited' : promotion['redemption_limit']} (${promotion['redemption_count']} used) · Until ${DateTime.parse(promotion['end_date']).toLocal().toString().split(' ')[0]}',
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
                        backgroundColor: theme.colorScheme.surface,
                        title: LocalizedText('Cancel Promotion',
                            style:
                                TextStyle(color: theme.colorScheme.onSurface)),
                        content: LocalizedText(
                            'Are you sure you want to cancel this promotion?',
                            style:
                                TextStyle(color: theme.colorScheme.onSurface)),
                        actions: <Widget>[
                          TextButton(
                            child: LocalizedText('No',
                                style: TextStyle(
                                    color: theme.colorScheme.primary)),
                            onPressed: () => Navigator.of(context).pop(false),
                          ),
                          TextButton(
                            child: LocalizedText('Yes',
                                style:
                                    TextStyle(color: theme.colorScheme.error)),
                            onPressed: () => Navigator.of(context).pop(true),
                          ),
                        ],
                      );
                    },
                  );

                  if (confirm == true) {
                    try {
                      setState(() {
                        _isLoadingCancel = true;
                      });
                      
                      final profileProvider =
                          Provider.of<ProfileProvider>(context, listen: false);
                      await profileProvider.cancelPromotion(promotion['pk']);
                      await profileProvider.getActivePromotions();

                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const LocalizedText('Promotion cancelled successfully'),
                            backgroundColor: theme.colorScheme.primary,
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const LocalizedText('Failed to cancel promotion'),
                            backgroundColor: theme.colorScheme.error,
                          ),
                        );
                      }
                    } finally {
                      if (mounted) {
                        setState(() {
                          _isLoadingCancel = false;
                        });
                      }
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                ),
                child: _isLoadingCancel
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            theme.colorScheme.onError,
                          ),
                        ),
                      )
                    : LocalizedText(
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
    if (_isLoading || _analytics['loading'] == true) {
      return const ShimmerDashboardCard();
    }

    return DashboardAnalyticsCard(
      items: [
        DashboardAnalyticsItem(
            label: 'POV Views:',
            value: _analytics['total_views']?.toString() ?? '0'),
        DashboardAnalyticsItem(
            label: 'New Subscriptions',
            value: _analytics['new_subscribers']?.toString() ?? '0'),
        DashboardAnalyticsItem(
            label: 'Total Revenue Earned:',
            value: _analytics['total_revenue']?.toString() ?? '0',
            isCurrency: true),
      ],
      timeRanges: const ['Last 30 days', 'Last 7 days', 'Today', 'Last Year'],
      selectedTimeRange: _selectedTimeRange,
      onTimeRangeChanged: (String newRange) async {
        setState(() {
          _selectedTimeRange = newRange;
          _analytics = {'loading': true};
        });

        final profileProvider =
            Provider.of<ProfileProvider>(context, listen: false);
        int timeSpan = 30;
        switch (newRange) {
          case 'Last 7 days':
            timeSpan = 7;
            break;
          case 'Today':
            timeSpan = 1;
            break;
          case 'Last Year':
            timeSpan = 365;
            break;
        }

        final analytics =
            await profileProvider.getAnalyticsOverview(timeSpan: timeSpan);

        setState(() {
          _analytics = analytics;
        });
      },
    );
  }

  Widget _buildVisionRequestsCard() {
    final theme = Theme.of(context);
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
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.mail_outline,
                color: theme.colorScheme.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LocalizedText(
                    'Side Quests',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontFamily: AppFonts.gilroyBold,
                    ),
                  ),
                  LocalizedText(
                    'Manage your side quests',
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
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (context) => VisionRequestListBottomSheet(
                      creatorId: currentCreator.pk,
                      isCreator: true,
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: LocalizedText(
                  'View',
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

  Widget _buildCollabInvites() {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            LocalizedText(
              'Collab Invites',
              style: TextStyle(
                  color: theme.colorScheme.onSurface,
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
              final profileProvider =
                  Provider.of<ProfileProvider>(context, listen: false);
              await profileProvider.acceptCollabInvite(_collabInvites[0]['id']);
              _loadCollabInvites(profileProvider);
            },
            onDecline: () async {
              final profileProvider =
                  Provider.of<ProfileProvider>(context, listen: false);
              await profileProvider
                  .declineCollabInvite(_collabInvites[0]['id']);
              _loadCollabInvites(profileProvider);
            },
          ),
      ],
    );
  }

  Widget _buildLatestLiveVisionCard(ThemeData theme) {
    final visionProvider = Provider.of<VisionProvider>(context);
    final latestLiveVision = visionProvider.latestLiveVision;

    if (_isLoading) {
      return const ShimmerDashboardCard();
    }

    if (latestLiveVision == null) {
      return const SizedBox.shrink();
    }

    return Card(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      margin: const EdgeInsets.only(bottom: 16, left: 4, right: 4),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CreatorPOVScreen(),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'LIVE',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Active Live Stream',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontFamily: AppFonts.gilroyBold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                latestLiveVision.title,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontFamily: AppFonts.gilroyMedium,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                latestLiveVision.description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.7),
                  fontFamily: AppFonts.gilroyRegular,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const CreatorPOVScreen(),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: const Text('Rejoin Stream'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUpcomingEventCard(ThemeData theme) {
    final eventProvider = Provider.of<EventProvider>(context);
    final nextEvent = eventProvider.nextHourEvent;

    if (_isLoading) {
      return const ShimmerDashboardCard();
    }

    if (nextEvent == null) {
      return const SizedBox.shrink();
    }

    final now = DateTime.now();
    // Convert UTC time to local time
    final eventTime = nextEvent.startTime.toLocal();
    final timeDifference = eventTime.difference(now);
    
    // If time difference is negative, event has started
    // If time difference is positive, event is upcoming
    final bool isStarted = timeDifference.isNegative;
    final bool isUpcoming = !timeDifference.isNegative;

    String getTimerText() {
      if (timeDifference.isNegative) {
        final hoursAgo = -timeDifference.inHours;
        final minutesAgo = (-timeDifference.inMinutes % 60);
        return 'Started ${hoursAgo}h ${minutesAgo}m ago';
      } else {
        final hours = timeDifference.inHours;
        final minutes = (timeDifference.inMinutes % 60);
        final seconds = (timeDifference.inSeconds % 60);
        return 'Starting in: ${hours}h ${minutes}m ${seconds}s';
      }
    }

    return Card(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (nextEvent.thumbnail != null && nextEvent.thumbnail!.isNotEmpty)
            ShaderMask(
              shaderCallback: (rect) {
                return LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    theme.colorScheme.surface.withOpacity(0.8),
                    theme.colorScheme.surface,
                  ],
                ).createShader(rect);
              },
              blendMode: BlendMode.dstIn,
              child: CachedNetworkImage(
                imageUrl: nextEvent.thumbnail!,
                width: double.infinity,
                height: 230,
                fit: BoxFit.cover,
                errorWidget: (context, url, error) {
                  return Container(
                    height: 228,
                    color: theme.colorScheme.surface,
                  );
                },
                placeholder: (context, url) => Container(
                  height: 228,
                  color: theme.colorScheme.surface,
                  child: Center(
                    child: CircularProgressIndicator(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ),
            )
          else
            Container(
              height: 228,
              width: double.infinity,
              color: theme.colorScheme.surfaceVariant,
              child: Center(
                child: Icon(
                  Icons.image,
                  size: 50,
                  color: theme.colorScheme.onSurfaceVariant.withOpacity(0.5),
                ),
              ),
            ),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isStarted ? Colors.red : theme.colorScheme.primary,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: LocalizedText(
                          isStarted ? 'STARTED' : 'UPCOMING',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          nextEvent.title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontFamily: AppFonts.gilroyBold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface.withOpacity(0.8),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.timer_outlined,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          getTimerText(),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontFamily: AppFonts.gilroyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface.withOpacity(0.8),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          size: 16,
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            // Use the converted local time for display
                            '${eventTime.hour.toString().padLeft(2, '0')}:${eventTime.minute.toString().padLeft(2, '0')} - ${eventTime.day}/${eventTime.month}/${eventTime.year}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurface.withOpacity(0.7),
                              fontFamily: AppFonts.gilroyRegular,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface.withOpacity(0.8),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      nextEvent.description,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                        fontFamily: AppFonts.gilroyRegular,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (isStarted)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => CreatorPOVScreen(
                                vision: nextEvent.vision,
                                eventId: nextEvent.pk,
                                isEvent: true,
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: theme.colorScheme.onPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: const LocalizedText('Go Live'),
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
}
