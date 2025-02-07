import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/models/event.dart';
import 'package:pov/services/api/vision_service.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/providers/EventProvider.dart';
import 'package:pov/providers/SubscriptionProvider.dart';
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

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _fetchVisions();
    _fetchPrivateVisions();
    _fetchHighlightedVisions();
    _fetchEvents();
    _checkSubscriptionStatus();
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

      // Only update state if still mounted after async work
      if (mounted) {
        setState(() {
          _isSubscribed = result['is_subscribed'] ?? false;
          _isFreePlan = result['subscription_type'] == 'free';
          _isCheckingSubscription = false;
        });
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
        final success =
            await subscriptionProvider.unsubscribe(widget.creator.pk);
        if (success && mounted) {
          setState(() {
            _isSubscribed = false;
            _isFreePlan = false;
            _isLoadingSubscription = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Successfully unsubscribed'),
              backgroundColor: Theme.of(context).colorScheme.primary,
            ),
          );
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
          appBar: const CreatorAppBar(),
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
                          Positioned(
                            left: 16,
                            bottom: -65,
                            child: IconButton(
                              icon: Icon(Icons.shopping_bag, size: 28),
                              color: colorScheme.primary,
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
                                      VisionRequestBottomSheet(
                                    creatorId: widget.creator.pk,
                                    creatorUsername: widget.creator.username ??
                                        'Unknown Creator',
                                  ),
                                );
                              },
                              tooltip: 'Request Private Vision',
                              style: IconButton.styleFrom(
                                backgroundColor: colorScheme.surface,
                                padding: const EdgeInsets.all(12),
                              ),
                            ),
                          ),
                          CreatorProfilePicture(
                              profileImageUrl: widget.creator.profilePicUrl),
                          Positioned(
                            right: 16,
                            bottom: -65,
                            child: IconButton(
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
                                      VisionRequestBottomSheet(
                                    creatorId: widget.creator.pk,
                                    creatorUsername: widget.creator.username ??
                                        'Unknown Creator',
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
                                backgroundColor: colorScheme.surface,
                                padding: const EdgeInsets.all(12),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 64),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CreatorInfoSection(
                              creatorName:
                                  widget.creator.username ?? 'Unknown Creator',
                              subscriberCount: widget.creator.subscribers,
                              bio: widget.creator.bio ?? 'No bio available',
                              isVerified: widget.creator.isVerified,
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: SubscribeButton(
                                    creatorId: widget.creator.pk,
                                    subscriptionPrice:
                                        widget.creator.subscriptionPrice,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton(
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
                                          VisionRequestBottomSheet(
                                        creatorId: widget.creator.pk,
                                        creatorUsername:
                                            widget.creator.username ??
                                                'Unknown Creator',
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
                                    backgroundColor: colorScheme.surface,
                                    padding: const EdgeInsets.all(12),
                                  ),
                                ),
                              ],
                            ),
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
                                      onTap: () {},
                                      onToggleReminder: () {},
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
                                    backgroundColor: primaryColorLight,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                      horizontal: 24,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.list_alt, color: Colors.white),
                                      SizedBox(width: 12),
                                      Flexible(
                                        child: Text(
                                          'View My Requests',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontFamily: 'GilroyBold',
                                            fontSize: 16,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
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
        if (_isLoadingSubscription)
          Container(
            color: Colors.black.withOpacity(0.5),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    valueColor:
                        AlwaysStoppedAnimation<Color>(colorScheme.primary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isSubscribed ? 'Unsubscribing...' : 'Subscribing...',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white,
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
