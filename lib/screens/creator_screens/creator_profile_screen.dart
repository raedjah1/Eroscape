import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/promotion.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/models/event.dart';
import 'package:pov/services/api/vision_service.dart';
import 'package:pov/widgets/bottomsheets/subscribtionbottomsheet.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/providers/EventProvider.dart';
import 'package:pov/providers/SubscriptionProvider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/widgets/creator/creator_app_bar.dart';
import 'package:pov/widgets/creator/creator_tab_bar.dart';
import 'package:pov/widgets/subscriptions/subscribe_button.dart';
import 'package:pov/widgets/visions/VisionCard.dart';
import 'package:pov/widgets/visions/ShimmerVisionCard.dart';
import 'package:pov/widgets/events/EventCard.dart';
import 'package:pov/widgets/events/ShimmerEventCard.dart';
import 'package:pov/screens/spectator_screens/watch_vision_screen.dart';
import 'package:pov/widgets/visions/vision_request_bottomsheet.dart';
import 'package:pov/widgets/visions/vision_request_list_bottomsheet.dart';
import 'package:pov/themes/constants.dart';
import '../../widgets/creator/creator_cover_image.dart';
import '../../widgets/creator/creator_info_section.dart';
import '../../widgets/creator/shimmer_creator_cover_image.dart';
import '../../widgets/creator/shimmer_creator_info_section.dart';
import '../../widgets/creator/shimmer_creator_profile_picture.dart';
import 'creator_profile_picture.dart';
import 'package:shimmer/shimmer.dart';
import 'package:pov/widgets/promotions/promotion_card.dart';
import 'package:pov/providers/PaymentsProvider.dart';
import 'package:pov/widgets/promotions/shimmer_promotion_card.dart';
import 'package:pov/widgets/bottomsheets/report_bottomsheet.dart';
import 'package:pov/screens/creator_screens/shop_screen.dart';

class _StickyTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  final Color backgroundColor;

  _StickyTabBarDelegate({
    required this.tabBar,
    required this.backgroundColor,
  });

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: backgroundColor,
      child: tabBar,
    );
  }

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  bool shouldRebuild(SliverPersistentHeaderDelegate oldDelegate) => false;
}

class CreatorProfileScreen extends StatefulWidget {
  final Creator creator;

  const CreatorProfileScreen({super.key, required this.creator});

  @override
  _CreatorProfileScreenState createState() => _CreatorProfileScreenState();
}

class _CreatorProfileScreenState extends State<CreatorProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Vision> _visions = [];
  List<Vision> _privateVisions = [];
  List<Event> _events = [];
  bool _isLoading = false;
  bool _isLoadingPrivate = false;
  bool _isLoadingEvents = false;
  bool _isSubscribed = false;
  bool _isLoadingSubscription = false;
  bool _isCheckingSubscription = true;
  int _currentPage = 1;
  int _privateCurrentPage = 1;
  int _eventsPage = 1;
  final ScrollController _scrollController = ScrollController();
  final ScrollController _privateScrollController = ScrollController();
  final ScrollController _eventsScrollController = ScrollController();
  bool _isFreePlan = false;
  List<Vision> _highlightedVisions = [];
  bool _isLoadingHighlights = false;
  int _highlightsCurrentPage = 1;
  final ScrollController _highlightsScrollController = ScrollController();
  late Future<List<Promotion>> _promotionsFuture;

  String _formatDate(DateTime date) {
    return "${date.day}/${date.month}/${date.year}";
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _promotionsFuture =
        Provider.of<SubscriptionProvider>(context, listen: false)
            .getCreatorPromotions(widget.creator.pk);

    // Use addPostFrameCallback to ensure the widget is built before checking subscription
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchVisions();
      _fetchPrivateVisions();
      _fetchHighlightedVisions();
      _fetchEvents();
      _checkSubscriptionStatus();
    });

    _scrollController.addListener(_onScroll);
    _privateScrollController.addListener(_onPrivateScroll);
    _highlightsScrollController.addListener(_onHighlightsScroll);
    _eventsScrollController.addListener(_onEventsScroll);
  }

  void _onScroll() {
    if (!_isLoading &&
        _scrollController.position.pixels ==
            _scrollController.position.maxScrollExtent) {
      _fetchVisions();
    }
  }

  void _onPrivateScroll() {
    if (!_isLoadingPrivate &&
        _privateScrollController.position.pixels ==
            _privateScrollController.position.maxScrollExtent) {
      _fetchPrivateVisions();
    }
  }

  void _onHighlightsScroll() {
    if (!_isLoadingHighlights &&
        _highlightsScrollController.position.pixels ==
            _highlightsScrollController.position.maxScrollExtent) {
      _fetchHighlightedVisions();
    }
  }

  void _onEventsScroll() {
    if (!_isLoadingEvents &&
        _eventsScrollController.position.pixels ==
            _eventsScrollController.position.maxScrollExtent) {
      _fetchEvents();
    }
  }

  Future<void> _fetchVisions() async {
    if (_isLoading || !mounted) return;

    setState(() => _isLoading = true);

    try {
      final visionProvider =
          Provider.of<VisionProvider>(context, listen: false);
      final visions = await visionProvider.getVisionsByCreator(
        widget.creator.pk,
        page: _currentPage,
      );

      if (mounted) {
        setState(() {
          _visions = _currentPage == 1 ? visions : [..._visions, ...visions];
          _currentPage++;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to load visions. Please try again.'),
            backgroundColor: Theme.of(context).colorScheme.error,
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _fetchVisions,
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _fetchPrivateVisions() async {
    if (_isLoadingPrivate || !mounted) return;

    setState(() => _isLoadingPrivate = true);

    try {
      final visionProvider =
          Provider.of<VisionProvider>(context, listen: false);
      final visions = await visionProvider.fetchPrivateVisions(
        widget.creator.pk,
        page: _privateCurrentPage,
      );

      if (mounted) {
        setState(() {
          _privateVisions = _privateCurrentPage == 1
              ? visions
              : [..._privateVisions, ...visions];
          _privateCurrentPage++;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                const Text('Failed to load private visions. Please try again.'),
            backgroundColor: Theme.of(context).colorScheme.error,
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _fetchPrivateVisions,
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingPrivate = false);
      }
    }
  }

  Future<void> _fetchHighlightedVisions() async {
    if (_isLoadingHighlights || !mounted) return;

    setState(() => _isLoadingHighlights = true);

    try {
      final visionProvider =
          Provider.of<VisionProvider>(context, listen: false);
      final visions = await visionProvider.getHighlightedVisions(
        widget.creator.pk,
        page: _highlightsCurrentPage,
      );

      if (mounted) {
        setState(() {
          _highlightedVisions = _highlightsCurrentPage == 1
              ? visions
              : [..._highlightedVisions, ...visions];
          _highlightsCurrentPage++;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
                'Failed to load highlighted visions. Please try again.'),
            backgroundColor: Theme.of(context).colorScheme.error,
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _fetchHighlightedVisions,
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingHighlights = false);
      }
    }
  }

  Future<void> _fetchEvents() async {
    if (_isLoadingEvents || !mounted) return;

    setState(() => _isLoadingEvents = true);

    try {
      final eventProvider = Provider.of<EventProvider>(context, listen: false);
      await eventProvider.fetchEventsByCreator(widget.creator.pk);
      final events = eventProvider.getEventsByCreator(widget.creator.pk);

      if (mounted) {
        setState(() {
          _events = _eventsPage == 1 ? events : [..._events, ...events];
          _eventsPage++;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to load events. Please try again.'),
            backgroundColor: Theme.of(context).colorScheme.error,
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _fetchEvents,
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingEvents = false;
        });
      }
    }
  }

  Future<void> _checkSubscriptionStatus() async {
    if (!mounted) return;

    // Set loading state before any async work
    if (mounted) {
      setState(() {
        _isCheckingSubscription = true;
      });
    }

    try {
      final subscriptionProvider =
          Provider.of<SubscriptionProvider>(context, listen: false);
      final Map<String, dynamic> result =
          await subscriptionProvider.checkSubscriptionStatus(widget.creator.pk);

      // Check if user is blocked by creator
      final bool isBlocked = result['is_blocked'] ?? false;
      
      if (isBlocked && mounted) {
        // Show dialog that user is blocked
        await showDialog(
          context: context,
          barrierDismissible: false, // User must tap button to close dialog
          builder: (BuildContext context) {
            return AlertDialog(
              title: const Text('Something went wrong'),
              content: const Text('Unfortunately, you cannot view this creator\'s content.'),
              actions: <Widget>[
                TextButton(
                  child: const Text('OK'),
                  onPressed: () {
                    Navigator.of(context).pop(); // Close dialog
                    Navigator.of(context).pop(); // Return to previous screen
                  },
                ),
              ],
            );
          },
        );
        
        return; // Exit the method early
      }

      // Only update state if still mounted after async work
      if (mounted) {
        setState(() {
          _isSubscribed = result['is_subscribed'] ?? false;
          _isFreePlan = result['subscription_type'] == 'free';
          _isCheckingSubscription = false;
        });

        // Update the subscription type in the provider
        if (result['subscription_type'] == 'paid') {
          subscriptionProvider.updateSubscriptionType(
              widget.creator.pk, SubscriptionType.paid);
              
          // Update end date if present
          if (result['end_date'] != null) {
            final endDate = DateTime.parse(result['end_date']);
            subscriptionProvider.updateSubscriptionEndDate(
                widget.creator.pk, endDate);
          }
        } else if (result['subscription_type'] == 'free') {
          subscriptionProvider.updateSubscriptionType(
              widget.creator.pk, SubscriptionType.free);
          subscriptionProvider.updateSubscriptionEndDate(
              widget.creator.pk, null);
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Failed to check subscription status: ${error.toString()}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
        setState(() {
          _isSubscribed = false;
          _isFreePlan = false;
          _isCheckingSubscription = false;
        });
      }
    }
  }

  Future<void> _handleSubscription() async {
    if (!mounted) return;

    final subscriptionProvider =
        Provider.of<SubscriptionProvider>(context, listen: false);

    // Set loading state before any async work
    if (mounted) {
      setState(() {
        _isLoadingSubscription = true;
      });
    }

    try {
      if (_isSubscribed) {
        final result =
            await subscriptionProvider.unsubscribe(widget.creator.pk);
        if (result['success'] && mounted) {
          final endDate = result['end_date'] != null ? 
              DateTime.parse(result['end_date']) : null;
              
          setState(() {
            _isSubscribed = false;
            _isFreePlan = false;
            _isLoadingSubscription = false;
          });

          if (endDate != null) {
            final formattedDate = _formatDate(endDate);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Successfully unsubscribed. Your premium access will continue until $formattedDate',
                ),
                backgroundColor: Theme.of(context).colorScheme.primary,
                duration: const Duration(seconds: 5),
              ),
            );

            // Keep subscription type as paid until end date
            subscriptionProvider.updateSubscriptionType(
                widget.creator.pk, SubscriptionType.paid);
            subscriptionProvider.updateSubscriptionEndDate(
                widget.creator.pk, endDate);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('Successfully unsubscribed'),
                backgroundColor: Theme.of(context).colorScheme.primary,
              ),
            );

            // Update subscription type to free immediately
            subscriptionProvider.updateSubscriptionType(
                widget.creator.pk, SubscriptionType.free);
            subscriptionProvider.updateSubscriptionEndDate(
                widget.creator.pk, null);
          }

          // Update subscription status
          setState(() {
            _isSubscribed = false;
            _isFreePlan = endDate == null;
          });

          final paymentsProvider =
              Provider.of<PaymentsProvider>(context, listen: false);
          await paymentsProvider.refreshCreditBalance();
        } else {
          throw Exception('Failed to unsubscribe');
        }
      } else {
        final type = widget.creator.subscriptionPrice > 0
            ? SubscriptionType.paid
            : SubscriptionType.free;

        final success =
            await subscriptionProvider.subscribe(widget.creator.pk, type);
        if (success && mounted) {
          final paymentsProvider =
              Provider.of<PaymentsProvider>(context, listen: false);
          await paymentsProvider.refreshCreditBalance();

          setState(() {
            _isSubscribed = true;
            _isFreePlan = type == SubscriptionType.free;
            _isLoadingSubscription = false;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(type == SubscriptionType.free
                  ? 'Successfully subscribed to free plan'
                  : 'Successfully subscribed to premium plan'),
              backgroundColor: Theme.of(context).colorScheme.primary,
            ),
          );
        } else {
          throw Exception('Failed to subscribe');
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: ${error.toString().replaceAll('Exception: ', '')}',
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _handleSubscription,
            ),
          ),
        );
        setState(() {
          _isLoadingSubscription = false;
        });
      }
    }
  }

  Widget _buildNotificationBell() {
    return Consumer2<SubscriptionProvider, ProfileProvider>(
      builder: (context, subscriptionProvider, profileProvider, _) {
        final hasReminder = subscriptionProvider.hasReminderEnabled(widget.creator.pk);

        return IconButton(
          icon: Icon(
            hasReminder ? Icons.notifications : Icons.notifications_outlined,
            color: hasReminder ? Theme.of(context).colorScheme.primary : null,
          ),
          onPressed: () async {
            try {
              // Store previous state
              final previousState = hasReminder;
              
              // Optimistically update UI
              subscriptionProvider.updateReminderStatus(widget.creator.pk, !hasReminder);

              // Make API call to toggle reminder
              final result = await profileProvider.toggleCreatorReminder(widget.creator.pk);
              
              if (!mounted) return;

              if (result['success'] == true) {
                final bool isReminded = result['is_reminded'] ?? !hasReminder;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(isReminded ? 'Notifications enabled' : 'Notifications disabled'),
                    backgroundColor: Theme.of(context).colorScheme.primary,
                  ),
                );
                // Ensure UI matches server state
                subscriptionProvider.updateReminderStatus(widget.creator.pk, isReminded);
                subscriptionProvider.checkSubscriptionStatus(widget.creator.pk);
              } else {
                // Revert to previous state on failure
                subscriptionProvider.updateReminderStatus(widget.creator.pk, previousState);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(result['message'] ?? 'Failed to update notification settings'),
                    backgroundColor: Theme.of(context).colorScheme.error,
                  ),
                );
              }
            } catch (error) {
              if (!mounted) return;
              
              // Revert to original state on error
              subscriptionProvider.updateReminderStatus(widget.creator.pk, hasReminder);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error updating notifications: ${error.toString()}'),
                  backgroundColor: Theme.of(context).colorScheme.error,
                ),
              );
            }
          },
          tooltip: hasReminder ? 'Disable notifications' : 'Enable notifications',
        );
      },
    );
  }
  
  Widget _buildReportButton() {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert),
      tooltip: 'More options',
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(0),
      elevation: 4,
      offset: const Offset(0, 4),
      color: Theme.of(context).colorScheme.surface,
      onSelected: (value) async {
        if (value == 'report') {
          // Open report bottom sheet
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (context) => ReportBottomSheet(
              type: 'creator',
              reportedUserId: widget.creator.pk,
            ),
          );
        } else if (value == 'block') {
          // Show confirmation dialog for blocking
          final shouldBlock = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              backgroundColor: Theme.of(context).colorScheme.surface,
              elevation: 8,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.error.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.block,
                      color: Theme.of(context).colorScheme.error,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Block Creator',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                      fontSize: 22,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.error.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.error.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    padding: const EdgeInsets.all(16),
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: Theme.of(context).colorScheme.error,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'You can unblock this creator later in your settings',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'Are you sure you want to block ${widget.creator.username}?',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You will no longer see their content and they won\'t be able to interact with you.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        style: TextButton.styleFrom(
                          foregroundColor: Theme.of(context).colorScheme.primary,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red.shade700,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          'Block',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            ),
          );
          
          if (shouldBlock == true && mounted) {
            try {
              final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
              final success = await profileProvider.blockUser(widget.creator.pk);
              
              if (!mounted) return;
              
              if (success) {
                // Show success message and navigate back
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${widget.creator.username} has been blocked'),
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    duration: const Duration(seconds: 2),
                  ),
                );
                Navigator.pop(context); // Return to previous screen
              } else {
                // Show error message
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Failed to block user. Please try again.'),
                    backgroundColor: Theme.of(context).colorScheme.error,
                  ),
                );
              }
            } catch (error) {
              if (!mounted) return;
              
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error: ${error.toString()}'),
                  backgroundColor: Theme.of(context).colorScheme.error,
                ),
              );
            }
          }
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          value: 'report',
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.flag_outlined,
                size: 18,
                color: Theme.of(context).colorScheme.onSurface,
              ),
              const SizedBox(width: 12),
              Text(
                'Report',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'block',
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.block,
                size: 18,
                color: Theme.of(context).colorScheme.onSurface,
              ),
              const SizedBox(width: 12),
              Text(
                'Block',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPromotionBanner(BuildContext context) {
    return Consumer<SubscriptionProvider>(
      builder: (context, subscriptionProvider, _) {
        // Don't show promotions if there's an existing subscription with end date
        final endDate = subscriptionProvider.getSubscriptionEndDate(widget.creator.pk);
        if (endDate != null) {
          return const SizedBox.shrink();
        }

        return FutureBuilder<List<Promotion>>(
          future: _promotionsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const ShimmerPromotionCard();
            }

            if (snapshot.hasError || (snapshot.data?.isEmpty ?? true)) {
              return const SizedBox.shrink();
            }

            final promotion = snapshot.data!.first;
            return PromotionCard(
              promotion: promotion,
              onSubscribe: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (context) => SubscriptionBottomSheet(
                    creditCost: widget.creator.subscriptionPrice.toInt(),
                    creatorId: widget.creator.pk,
                  ),
                );
              },
            );
          },
        );
      }
    );
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _privateScrollController.removeListener(_onPrivateScroll);
    _highlightsScrollController.removeListener(_onHighlightsScroll);
    _eventsScrollController.removeListener(_onEventsScroll);
    _scrollController.dispose();
    _privateScrollController.dispose();
    _highlightsScrollController.dispose();
    _eventsScrollController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (_isCheckingSubscription) {
      return Scaffold(
        appBar: const CreatorAppBar(),
        body: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                const ShimmerCreatorCoverImage(),
                Positioned(
                  bottom: -50,
                  left: MediaQuery.of(context).size.width / 2 - 50,
                  child: const ShimmerCreatorProfilePicture(),
                ),
              ],
            ),
            const SizedBox(height: 64),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: ShimmerCreatorInfoSection(),
            ),
          ],
        ),
      );
    }
    return Stack(
      children: [
        Scaffold(
          appBar: CreatorAppBar(
            notificationIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildNotificationBell(),
                _buildReportButton(),
              ],
            ),
          ),
          body: NestedScrollView(
            physics: const ClampingScrollPhysics(),
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          CreatorCoverImage(
                              coverImageUrl: widget.creator.coverPicUrl),
                          CreatorProfilePicture(
                              profileImageUrl: widget.creator.profilePicUrl),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Action buttons row
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    colorScheme.primary.withOpacity(0.15),
                                    colorScheme.primary.withOpacity(0.05),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                              child: IconButton(
                                icon: Icon(
                                  Icons.shopping_bag,
                                  color: colorScheme.primary,
                                  size: 28,
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => ShopScreen(
                                        creatorId: widget.creator.pk,
                                      ),
                                    ),
                                  );
                                },
                                tooltip: 'Creator Shop',
                                style: IconButton.styleFrom(
                                  padding: const EdgeInsets.all(12),
                                ),
                              ),
                            ),
                            Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    colorScheme.primary.withOpacity(0.15),
                                    colorScheme.primary.withOpacity(0.05),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                              child: IconButton(
                                onPressed: () {
                                  showModalBottomSheet(
                                    context: context,
                                    isScrollControlled: true,
                                    backgroundColor: theme.scaffoldBackgroundColor,
                                    shape: const RoundedRectangleBorder(
                                      borderRadius: BorderRadius.vertical(
                                        top: Radius.circular(20),
                                      ),
                                    ),
                                    builder: (context) => VisionRequestBottomSheet(
                                      creatorId: widget.creator.pk,
                                      creatorUsername: widget.creator.username ?? 'Unknown Creator',
                                    ),
                                  );
                                },
                                icon: Icon(
                                  Icons.video_call,
                                  color: colorScheme.primary,
                                  size: 28,
                                ),
                                tooltip: 'Request Private Vision',
                                style: IconButton.styleFrom(
                                  padding: const EdgeInsets.all(12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Column(
                          children: [
                            CreatorInfoSection(
                              creatorName:
                                  widget.creator.username ?? 'Unknown Creator',
                              subscriberCount: widget.creator.subscribers,
                              bio: widget.creator.bio ?? 'No bio available',
                              isVerified: widget.creator.isVerified,
                            ),
                            _buildPromotionBanner(context),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Consumer<SubscriptionProvider>(
                                  builder: (context, subscriptionProvider, _) {
                                    final subscriptionType =
                                        subscriptionProvider
                                            .getSubscriptionType(
                                                widget.creator.pk);
                                    final isPremium = subscriptionType ==
                                        SubscriptionType.paid;
                                    final isFree = subscriptionType ==
                                        SubscriptionType.free;
                                    final isActive = subscriptionProvider.isSubscribedToCreator(widget.creator.pk);
                                    final endDate = subscriptionProvider.getSubscriptionEndDate(widget.creator.pk);

                                    // Only show unsubscribe button if actively subscribed
                                    if (isActive && isPremium) {
                                      return Expanded(
                                        child: Column(
                                          children: [
                                            ElevatedButton(
                                              onPressed: _isLoadingSubscription
                                                  ? null
                                                  : () async {
                                                      // Show confirmation dialog before unsubscribing
                                                      final shouldUnsubscribe =
                                                          await showDialog<bool>(
                                                        context: context,
                                                        builder: (context) =>
                                                            AlertDialog(
                                                          shape: RoundedRectangleBorder(
                                                            borderRadius: BorderRadius.circular(20),
                                                          ),
                                                          backgroundColor: Theme.of(context).colorScheme.surface,
                                                          elevation: 8,
                                                          title: Column(
                                                            crossAxisAlignment: CrossAxisAlignment.center,
                                                            children: [
                                                              Container(
                                                                width: 60,
                                                                height: 60,
                                                                decoration: BoxDecoration(
                                                                  color: Colors.red.withOpacity(0.1),
                                                                  shape: BoxShape.circle,
                                                                ),
                                                                child: const Icon(
                                                                  Icons.unsubscribe,
                                                                  color: Colors.red,
                                                                  size: 32,
                                                                ),
                                                              ),
                                                              const SizedBox(height: 16),
                                                              Text(
                                                                'Unsubscribe?',
                                                                textAlign: TextAlign.center,
                                                                style: TextStyle(
                                                                  color: Theme.of(context).colorScheme.onSurface,
                                                                  fontWeight: FontWeight.bold,
                                                                  fontSize: 22,
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                          content: Column(
                                                            mainAxisSize: MainAxisSize.min,
                                                            children: [
                                                              Container(
                                                                padding: const EdgeInsets.all(12),
                                                                decoration: BoxDecoration(
                                                                  color: primaryColorLight.withOpacity(0.1),
                                                                  borderRadius: BorderRadius.circular(12),
                                                                  border: Border.all(
                                                                    color: primaryColorLight.withOpacity(0.3),
                                                                    width: 1,
                                                                  ),
                                                                ),
                                                                child: Row(
                                                                  children: [
                                                                    Icon(
                                                                      Icons.info_outline,
                                                                      color: primaryColorLight,
                                                                      size: 20,
                                                                    ),
                                                                    const SizedBox(width: 8),
                                                                    Expanded(
                                                                      child: Text(
                                                                        'You will continue to have access until the end of your current billing cycle.',
                                                                        style: TextStyle(
                                                                          color: Theme.of(context).colorScheme.onSurface,
                                                                          fontSize: 14,
                                                                        ),
                                                                      ),
                                                                    ),
                                                                  ],
                                                                ),
                                                              ),
                                                              const SizedBox(height: 16),
                                                              Text(
                                                                'Are you sure you want to unsubscribe from ${widget.creator.username}\'s premium plan?',
                                                                textAlign: TextAlign.center,
                                                                style: TextStyle(
                                                                  color: Theme.of(context).colorScheme.onSurface,
                                                                  fontSize: 16,
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                          actions: [
                                                            Row(
                                                              children: [
                                                                Expanded(
                                                                  child: TextButton(
                                                                    onPressed: () =>
                                                                        Navigator.pop(
                                                                            context,
                                                                            false),
                                                                    style: TextButton.styleFrom(
                                                                      foregroundColor: Theme.of(context).colorScheme.primary,
                                                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                                                      shape: RoundedRectangleBorder(
                                                                        borderRadius: BorderRadius.circular(12),
                                                                        side: BorderSide(
                                                                          color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                                                                          width: 1,
                                                                        ),
                                                                      ),
                                                                    ),
                                                                    child: Text(
                                                                        'Cancel',
                                                                        style: TextStyle(
                                                                          fontWeight: FontWeight.w600,
                                                                          color: Theme.of(context).colorScheme.primary,
                                                                        ),
                                                                    ),
                                                                  ),
                                                                ),
                                                                const SizedBox(width: 12),
                                                                Expanded(
                                                                  child: ElevatedButton(
                                                                    onPressed: () =>
                                                                        Navigator.pop(
                                                                            context,
                                                                            true),
                                                                    style: ElevatedButton.styleFrom(
                                                                      backgroundColor: Colors.red,
                                                                      foregroundColor: Colors.white,
                                                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                                                      shape: RoundedRectangleBorder(
                                                                        borderRadius: BorderRadius.circular(12),
                                                                      ),
                                                                    ),
                                                                    child: const Text(
                                                                        'Unsubscribe',
                                                                        style: TextStyle(
                                                                          fontWeight: FontWeight.w600,
                                                                          color: Colors.white,
                                                                        ),
                                                                    ),
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ],
                                                          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                                        ),
                                                      );

                                                      if (shouldUnsubscribe ==
                                                          true) {
                                                        try {
                                                          setState(() {
                                                            _isLoadingSubscription =
                                                                true;
                                                          });

                                                          final result =
                                                              await subscriptionProvider
                                                                  .unsubscribe(
                                                                      widget.creator
                                                                          .pk);

                                                          if (!mounted) return;

                                                          if (result['success']) {
                                                            final endDate = DateTime.parse(result['end_date']);
                                                            final formattedDate = _formatDate(endDate);
                                                            
                                                            final paymentsProvider =
                                                                Provider.of<
                                                                        PaymentsProvider>(
                                                                    context,
                                                                    listen: false);
                                                            await paymentsProvider
                                                                .refreshCreditBalance();

                                                            // Update subscription status and end date
                                                            setState(() {
                                                              _isSubscribed = false;
                                                              _isFreePlan = false;
                                                            });

                                                            // Update subscription type and end date in provider
                                                            subscriptionProvider.updateSubscriptionEndDate(
                                                                widget.creator.pk,
                                                                endDate);
                                                            subscriptionProvider.updateSubscriptionType(
                                                                widget.creator.pk,
                                                                SubscriptionType.free);

                                                            // Refresh subscription status
                                                            await _checkSubscriptionStatus();
                                                          } else {
                                                            throw Exception(
                                                                'Failed to unsubscribe');
                                                          }
                                                        } catch (error) {
                                                          if (!mounted) return;

                                                          ScaffoldMessenger.of(
                                                                  context)
                                                              .showSnackBar(
                                                            SnackBar(
                                                              content: Text(
                                                                  'Error: ${error.toString().replaceAll('Exception: ', '')}'),
                                                              backgroundColor:
                                                                  Theme.of(context)
                                                                      .colorScheme
                                                                      .error,
                                                            ),
                                                          );
                                                        } finally {
                                                          if (mounted) {
                                                            setState(() {
                                                              _isLoadingSubscription =
                                                                  false;
                                                            });
                                                          }
                                                        }
                                                      }
                                                    },
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.red,
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 6,
                                                ),
                                                minimumSize: const Size(0, 36),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                              ),
                                              child: _isLoadingSubscription
                                                  ? const SizedBox(
                                                      height: 20,
                                                      width: 20,
                                                      child:
                                                          CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        valueColor:
                                                            AlwaysStoppedAnimation<
                                                                    Color>(
                                                                Colors.white),
                                                      ),
                                                    )
                                                  : Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment.center,
                                                      mainAxisSize:
                                                          MainAxisSize.max,
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment.center,
                                                      children: [
                                                        const Icon(
                                                          Icons.close,
                                                          size: 20,
                                                          color: Colors.white,
                                                        ),
                                                        const SizedBox(width: 8),
                                                        Text(
                                                          'Unsubscribe',
                                                          style: Theme.of(context)
                                                              .textTheme
                                                              .bodyMedium
                                                              ?.copyWith(
                                                                color: Colors.white,
                                                                fontWeight:
                                                                    FontWeight.bold,
                                                                fontSize: 14,
                                                              ),
                                                        ),
                                                      ],
                                                    ),
                                            ),
                                            if (endDate != null)
                                              Padding(
                                                padding: const EdgeInsets.only(top: 8.0),
                                                child: Text(
                                                  'Premium access until ${_formatDate(endDate)}',
                                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                    color: Theme.of(context).colorScheme.primary,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                  textAlign: TextAlign.center,
                                                ),
                                              ),
                                          ],
                                        ),
                                      );
                                    }

                                    // No active subscription case
                                    return Expanded(
                                      child: Column(
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: endDate != null ? ElevatedButton(
                                                  onPressed: _isLoadingSubscription ? null : () async {
                                                    final endDate = subscriptionProvider.getSubscriptionEndDate(widget.creator.pk);
                                                    // If there's an end date, show renewal dialog and exit
                                                    if (endDate != null) {
                                                      final formattedDate = _formatDate(endDate);
                                                      await showDialog(
                                                        context: context,
                                                        builder: (context) => AlertDialog(
                                                          title: const Text('Previous Subscription'),
                                                          content: Text('By subscribing again, your subscription will be renewed on ' + formattedDate),
                                                          actions: [
                                                            TextButton(
                                                              onPressed: () => Navigator.pop(context),
                                                              child: const Text('OK'),
                                                            ),
                                                          ],
                                                        ),
                                                      );
                                                    }
                                                    
                                                    final paymentResult = await showModalBottomSheet<bool>(
                                                      context: context,
                                                      isScrollControlled: true,
                                                      backgroundColor: Colors.transparent,
                                                      builder: (context) {
                                                        return SubscriptionBottomSheet(
                                                          creditCost: widget.creator.subscriptionPrice.toInt(),
                                                          creatorId: widget.creator.pk,
                                                        );
                                                      }
                                                    );
                                                    
                                                    if (paymentResult == true && mounted) {
                                                      final success = await subscriptionProvider.subscribe(widget.creator.pk, SubscriptionType.paid);
                                                      if (success && mounted) {
                                                        final paymentsProvider =
                                                            Provider.of<
                                                                    PaymentsProvider>(
                                                                context,
                                                                listen: false);
                                                        paymentsProvider.refreshCreditBalance();
                                                        ScaffoldMessenger.of(
                                                                context)
                                                            .showSnackBar(
                                                          SnackBar(
                                                            content: const Text('Successfully subscribed to premium plan'),
                                                            backgroundColor: Theme.of(context).colorScheme.primary,
                                                          ),
                                                        );
                                                      }
                                                    }
                                                  },
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: theme.colorScheme.primary,
                                                    padding: const EdgeInsets.symmetric(
                                                      horizontal: 12,
                                                      vertical: 6,
                                                    ),
                                                    minimumSize: const Size(0, 36),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius: BorderRadius.circular(8),
                                                    ),
                                                  ),
                                                  child: Row(
                                                    mainAxisAlignment: MainAxisAlignment.center,
                                                    mainAxisSize: MainAxisSize.max,
                                                    crossAxisAlignment: CrossAxisAlignment.center,
                                                    children: [
                                                      const Icon(
                                                        Icons.add,
                                                        size: 20,
                                                        color: Colors.white,
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Text(
                                                        'Subscribe',
                                                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                          color: Colors.white,
                                                          fontWeight: FontWeight.bold,
                                                          fontSize: 14,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ) : SubscribeButton(
                                                  creatorId: widget.creator.pk,
                                                  subscriptionPrice: widget.creator.subscriptionPrice,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: ElevatedButton(
                                                  onPressed: _isLoadingSubscription ? null : () async {
                                                    final endDate = subscriptionProvider.getSubscriptionEndDate(widget.creator.pk);
                                                    // If there's an end date, show renewal dialog and exit
                                                    if (endDate != null) {
                                                      final formattedDate = _formatDate(endDate);
                                                      await showDialog(
                                                        context: context,
                                                        builder: (context) => AlertDialog(
                                                          title: const Text('Previous Subscription'),
                                                          content: Text('By subscribing again, your subscription will be renewed on ' + formattedDate),
                                                          actions: [
                                                            TextButton(
                                                              onPressed: () => Navigator.pop(context),
                                                              child: const Text('OK'),
                                                            ),
                                                          ],
                                                        ),
                                                      );
                                                    }
                                                    
                                                    final paymentResult = await showModalBottomSheet<bool>(
                                                      context: context,
                                                      isScrollControlled: true,
                                                      backgroundColor: Colors.transparent,
                                                      builder: (context) {
                                                        return SubscriptionBottomSheet(
                                                          creditCost: widget.creator.subscriptionPrice.toInt(),
                                                          creatorId: widget.creator.pk,
                                                        );
                                                      }
                                                    );
                                                    
                                                    if (paymentResult == true && mounted) {
                                                      final success = await subscriptionProvider.subscribe(widget.creator.pk, SubscriptionType.paid);
                                                      if (success && mounted) {
                                                        final paymentsProvider =
                                                            Provider.of<
                                                                    PaymentsProvider>(
                                                                context,
                                                                listen: false);
                                                        paymentsProvider.refreshCreditBalance();
                                                        ScaffoldMessenger.of(
                                                                context)
                                                            .showSnackBar(
                                                          SnackBar(
                                                            content: const Text('Successfully subscribed to premium plan'),
                                                            backgroundColor: Theme.of(context).colorScheme.primary,
                                                          ),
                                                        );
                                                      }
                                                    }
                                                  },
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: Colors.amber[700],
                                                    padding: const EdgeInsets.symmetric(
                                                      horizontal: 12,
                                                      vertical: 6,
                                                    ),
                                                    minimumSize: const Size(0, 36),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius: BorderRadius.circular(8),
                                                    ),
                                                  ),
                                                  child: Row(
                                                    mainAxisAlignment: MainAxisAlignment.center,
                                                    mainAxisSize: MainAxisSize.max,
                                                    crossAxisAlignment: CrossAxisAlignment.center,
                                                    children: [
                                                      const Icon(
                                                        Icons.workspace_premium,
                                                        size: 20,
                                                        color: Colors.white,
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Text(
                                                        'Premium',
                                                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                          color: Colors.white,
                                                          fontWeight: FontWeight.bold,
                                                          fontSize: 14,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (endDate != null)
                                            Padding(
                                              padding: const EdgeInsets.only(top: 8.0),
                                              child: Text(
                                                'Premium access until ${_formatDate(endDate)}',
                                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                  color: Theme.of(context).colorScheme.primary,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                                textAlign: TextAlign.center,
                                              ),
                                            ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 8,),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SliverOverlapAbsorber(
                  handle:
                      NestedScrollView.sliverOverlapAbsorberHandleFor(context),
                  sliver: SliverPersistentHeader(
                    delegate: _StickyTabBarDelegate(
                      tabBar: TabBar(
                        controller: _tabController,
                        labelColor: theme.colorScheme.primary,
                        unselectedLabelColor:
                            theme.colorScheme.onSurface.withValues(),
                        indicatorColor: theme.colorScheme.primary,
                        indicatorWeight: 2,
                        labelStyle: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                        unselectedLabelStyle:
                            theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.normal,
                          fontSize: 13,
                        ),
                        labelPadding:
                            const EdgeInsets.symmetric(horizontal: 8.0),
                        tabs: const [
                          Tab(text: 'Visions'),
                          Tab(text: 'Highlights'),
                          Tab(text: 'Events'),
                          Tab(text: 'For Me'),
                        ],
                      ),
                      backgroundColor: theme.scaffoldBackgroundColor,
                    ),
                    pinned: true,
                    floating: true,
                  ),
                ),
              ];
            },
            body: TabBarView(
              controller: _tabController,
              children: [
                SafeArea(
                  top: false,
                  bottom: false,
                  child: Builder(
                    builder: (BuildContext context) {
                      return CustomScrollView(
                        key: const PageStorageKey<String>('Visions'),
                        slivers: <Widget>[
                          SliverOverlapInjector(
                            handle:
                                NestedScrollView.sliverOverlapAbsorberHandleFor(
                                    context),
                          ),
                          if (_isLoading && _visions.isEmpty)
                            SliverToBoxAdapter(
                              child: Column(
                                children: List.generate(
                                  3,
                                  (index) => const Padding(
                                    padding: EdgeInsets.only(bottom: 16.0),
                                    child: ShimmerVisionCard(),
                                  ),
                                ),
                              ),
                            )
                          else if (_visions.isEmpty)
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.videocam_off,
                                      size: 48,
                                      color: colorScheme.onSurface.withValues(),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${widget.creator.username} hasn\'t posted any visions yet',
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        color: colorScheme.onSurface,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 8),
                                    TextButton(
                                      onPressed: _fetchVisions,
                                      child: const Text('Retry'),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            SliverPadding(
                              padding: const EdgeInsets.all(8.0),
                              sliver: SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (BuildContext context, int index) {
                                    if (index >= _visions.length) {
                                      return const Padding(
                                        padding: EdgeInsets.only(bottom: 16.0),
                                        child: ShimmerVisionCard(),
                                      );
                                    }
                                    return VisionCard(
                                      vision: _visions[index],
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                WatchVisionScreen(
                                              visions: _visions,
                                              enableRecommendations: true,
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                  childCount:
                                      _visions.length + (_isLoading ? 3 : 0),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                SafeArea(
                  top: false,
                  bottom: false,
                  child: Builder(
                    builder: (BuildContext context) {
                      return CustomScrollView(
                        key: const PageStorageKey<String>('Highlights'),
                        slivers: <Widget>[
                          SliverOverlapInjector(
                            handle:
                                NestedScrollView.sliverOverlapAbsorberHandleFor(
                                    context),
                          ),
                          if (_isLoadingHighlights &&
                              _highlightedVisions.isEmpty)
                            SliverToBoxAdapter(
                              child: Column(
                                children: List.generate(
                                  3,
                                  (index) => const Padding(
                                    padding: EdgeInsets.only(bottom: 16.0),
                                    child: ShimmerVisionCard(),
                                  ),
                                ),
                              ),
                            )
                          else if (_highlightedVisions.isEmpty)
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.star_border,
                                      size: 48,
                                      color: colorScheme.onSurface
                                          .withOpacity(0.5),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${widget.creator.username} hasn\'t added any highlights yet',
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        color: colorScheme.onSurface,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 8),
                                    TextButton(
                                      onPressed: _fetchHighlightedVisions,
                                      child: const Text('Retry'),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            SliverPadding(
                              padding: const EdgeInsets.all(8.0),
                              sliver: SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (BuildContext context, int index) {
                                    if (index >= _highlightedVisions.length) {
                                      return const Padding(
                                        padding: EdgeInsets.only(bottom: 16.0),
                                        child: ShimmerVisionCard(),
                                      );
                                    }
                                    return VisionCard(
                                      vision: _highlightedVisions[index],
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                WatchVisionScreen(
                                              visions: _highlightedVisions,
                                              enableRecommendations: false,
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                  childCount: _highlightedVisions.length +
                                      (_isLoadingHighlights ? 3 : 0),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                SafeArea(
                  top: false,
                  bottom: false,
                  child: Builder(
                    builder: (BuildContext context) {
                      return CustomScrollView(
                        key: const PageStorageKey<String>('Events'),
                        slivers: <Widget>[
                          SliverOverlapInjector(
                            handle:
                                NestedScrollView.sliverOverlapAbsorberHandleFor(
                                    context),
                          ),
                          if (_isLoadingEvents && _events.isEmpty)
                            SliverToBoxAdapter(
                              child: Column(
                                children: List.generate(
                                  3,
                                  (index) => const Padding(
                                    padding: EdgeInsets.only(bottom: 16.0),
                                    child: ShimmerEventCard(),
                                  ),
                                ),
                              ),
                            )
                          else if (_events.isEmpty)
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.event_busy,
                                      size: 48,
                                      color: colorScheme.onSurface
                                          .withOpacity(0.5),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${widget.creator.username} hasn\'t posted any events yet',
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        color: colorScheme.onSurface,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 8),
                                    TextButton(
                                      onPressed: _fetchEvents,
                                      child: const Text('Retry'),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            SliverPadding(
                              padding: const EdgeInsets.all(8.0),
                              sliver: SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (BuildContext context, int index) {
                                    if (index >= _events.length) {
                                      return const Padding(
                                        padding: EdgeInsets.only(bottom: 16.0),
                                        child: ShimmerEventCard(),
                                      );
                                    }
                                    return EventCard(
                                      event: _events[index],
                                    );
                                  },
                                  childCount: _events.length +
                                      (_isLoadingEvents ? 3 : 0),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                SafeArea(
                  top: false,
                  bottom: false,
                  child: Builder(
                    builder: (BuildContext context) {
                      return CustomScrollView(
                        key: const PageStorageKey<String>('ForMe'),
                        slivers: <Widget>[
                          SliverOverlapInjector(
                            handle:
                                NestedScrollView.sliverOverlapAbsorberHandleFor(
                                    context),
                          ),
                          SliverToBoxAdapter(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16.0,
                                vertical: 8.0,
                              ),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minWidth: double.infinity,
                                ),
                                child: ElevatedButton(
                                  onPressed: () {
                                    showModalBottomSheet(
                                      context: context,
                                      isScrollControlled: true,
                                      backgroundColor:
                                          theme.scaffoldBackgroundColor,
                                      shape: const RoundedRectangleBorder(
                                        borderRadius: BorderRadius.vertical(
                                          top: Radius.circular(20),
                                        ),
                                      ),
                                      builder: (context) =>
                                          VisionRequestListBottomSheet(
                                        creatorId: widget.creator.pk,
                                      ),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: theme.colorScheme.primary.withOpacity(0.9),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                      horizontal: 24,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    elevation: 0,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.list_alt,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                      SizedBox(width: 10),
                                      Text(
                                        'View My Requests',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          letterSpacing: 0.3,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (_isLoadingPrivate && _privateVisions.isEmpty)
                            SliverToBoxAdapter(
                              child: Column(
                                children: List.generate(
                                  3,
                                  (index) => const Padding(
                                    padding: EdgeInsets.only(bottom: 16.0),
                                    child: ShimmerVisionCard(),
                                  ),
                                ),
                              ),
                            )
                          else if (_privateVisions.isEmpty)
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.person_outline,
                                      size: 48,
                                      color: colorScheme.onSurface
                                          .withOpacity(0.5),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${widget.creator.username} hasn\'t created any personalized content yet',
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        color: colorScheme.onSurface,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 8),
                                    TextButton(
                                      onPressed: _fetchPrivateVisions,
                                      child: const Text('Retry'),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            SliverPadding(
                              padding: const EdgeInsets.all(8.0),
                              sliver: SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (BuildContext context, int index) {
                                    if (index >= _privateVisions.length) {
                                      return const Padding(
                                        padding: EdgeInsets.only(bottom: 16.0),
                                        child: ShimmerVisionCard(),
                                      );
                                    }
                                    return VisionCard(
                                      vision: _privateVisions[index],
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                WatchVisionScreen(
                                              visions: _privateVisions,
                                              enableRecommendations: false,
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                  childCount: _privateVisions.length +
                                      (_isLoadingPrivate ? 3 : 0),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
