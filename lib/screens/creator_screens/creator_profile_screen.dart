import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/models/event.dart';
import 'package:pov/services/api/vision_service.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/providers/EventProvider.dart';
import 'package:pov/widgets/creator/creator_app_bar.dart';
import 'package:pov/widgets/creator/creator_tab_bar.dart';
import 'package:pov/widgets/subscriptions/subscribe_button.dart';
import 'package:pov/widgets/visions/VisionCard.dart';
import 'package:pov/widgets/visions/ShimmerVisionCard.dart';
import 'package:pov/widgets/events/EventCard.dart';
import 'package:pov/widgets/events/ShimmerEventCard.dart';
import 'package:pov/screens/spectator_screens/watch_vision_screen.dart';
import '../../widgets/creator/creator_cover_image.dart';
import '../../widgets/creator/creator_info_section.dart';
import 'creator_profile_picture.dart';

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
  List<Event> _events = [];
  bool _isLoading = false;
  bool _isLoadingEvents = false;
  int _currentPage = 1;
  int _eventsPage = 1;
  final ScrollController _scrollController = ScrollController();
  final ScrollController _eventsScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _fetchVisions();
    _fetchEvents();
    _scrollController.addListener(_onScroll);
    _eventsScrollController.addListener(_onEventsScroll);
  }

  void _onScroll() {
    if (!_isLoading &&
        _scrollController.position.pixels ==
            _scrollController.position.maxScrollExtent) {
      _fetchVisions();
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
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final visionProvider =
          Provider.of<VisionProvider>(context, listen: false);
      final visions = await visionProvider.getVisionsByCreator(
        widget.creator.pk,
        page: _currentPage,
      );

      setState(() {
        if (_currentPage == 1) {
          _visions = visions;
        } else {
          _visions.addAll(visions);
        }
        _currentPage++;
      });
    } catch (error) {
      print('Error fetching visions: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to load visions. Please try again.'),
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchEvents() async {
    if (_isLoadingEvents) return;

    setState(() {
      _isLoadingEvents = true;
    });

    try {
      final eventProvider = Provider.of<EventProvider>(context, listen: false);
      await eventProvider.fetchEventsByCreator(widget.creator.pk);
      final events = eventProvider.getEventsByCreator(widget.creator.pk);

      setState(() {
        if (_eventsPage == 1) {
          _events = events;
        } else {
          _events.addAll(events);
        }
        _eventsPage++;
      });
    } catch (error) {
      print('Error fetching events: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to load events. Please try again.'),
        ),
      );
    } finally {
      setState(() {
        _isLoadingEvents = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    _eventsScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: const CreatorAppBar(),
      body: NestedScrollView(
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
                  const SizedBox(height: 72),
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
                        const SizedBox(height: 16),
                        Center(
                          child: SubscribeButton(
                            onSubscribe: () {
                              print('Subscribed to ${widget.creator.username}');
                            },
                          ),
                        ),
                        const SizedBox(height: 16),
                        CreatorTabBar(tabController: _tabController),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ];
        },
        body: TabBarView(
          controller: _tabController,
          children: [
            _visions.isEmpty && !_isLoading
                ? Center(
                    child: Text('No visions available',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: colorScheme.onSurface,
                        )))
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _visions.length +
                        (_isLoading
                            ? 3
                            : 0), // Show 3 shimmer cards while loading
                    itemBuilder: (context, index) {
                      if (index >= _visions.length) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16.0),
                          child: ShimmerVisionCard(),
                        );
                      }
                      return VisionCard(
                        vision: _visions[index],
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => WatchVisionScreen(
                                visions: _visions,
                                enableRecommendations: true,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
            Center(
                child: Text('Highlights',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: colorScheme.onSurface,
                    ))),
            _events.isEmpty && !_isLoadingEvents
                ? Center(
                    child: Text('No events available',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: colorScheme.onSurface,
                        )))
                : ListView.builder(
                    controller: _eventsScrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _events.length + (_isLoadingEvents ? 3 : 0),
                    itemBuilder: (context, index) {
                      if (index >= _events.length) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16.0),
                          child: ShimmerEventCard(),
                        );
                      }
                      return EventCard(
                        event: _events[index],
                        onTap: () {},
                        onToggleReminder: () {},
                      );
                    },
                  ),
          ],
        ),
      ),
    );
  }
}
