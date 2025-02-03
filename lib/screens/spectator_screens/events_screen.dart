import 'package:flutter/material.dart';
import 'package:pov/models/event.dart';
import 'package:pov/models/hashtag.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:pov/widgets/events/EventCard.dart';
import 'package:pov/widgets/events/FullEventCard.dart';
import 'package:pov/widgets/events/ShimmerEventCard.dart';
import 'package:pov/widgets/events/ShimmerFullEventCard.dart';
import 'package:pov/widgets/hashtag/HomeHashtagButton.dart';
import 'package:pov/widgets/hashtag/PlaceholderHashtagButton.dart';
import 'package:provider/provider.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  _EventsScreenState createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  List<Event> _popularEvents = [];
  List<Event> _recommendedEvents = [];
  List<HashTag> _hashtags = [];
  bool _isLoadingHashtags = true;
  bool _isLoadingPopular = true;
  bool _isLoadingMorePopular = false;
  bool _isLoadingRecommended = true;
  bool _isLoadingMoreRecommended = false;
  String? _selectedInterest;
  late ScrollController _scrollController;
  late APIIntegrationService apiService;
  int _popularPage = 1;
  int _recommendedPage = 1;
  final bool _showHashtags = true;
  bool _hasMorePopular = true;
  bool _hasMoreRecommended = true;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onVerticalScroll);
    apiService = Provider.of<APIIntegrationService>(context, listen: false);
    _initializeData();
  }

  void _initializeData() {
    _fetchUserInterests();
    _fetchPopularEvents();
    _fetchRecommendedEvents();
  }

  Future<void> _onRefresh() async {
    setState(() {
      _popularPage = 1;
      _recommendedPage = 1;
      _popularEvents = [];
      _recommendedEvents = [];
      _isLoadingPopular = true;
      _isLoadingRecommended = true;
      _isLoadingMorePopular = false;
      _isLoadingMoreRecommended = false;
      _hasMorePopular = true;
      _hasMoreRecommended = true;
    });

    try {
      // Wait for all fetches to complete
      await Future.wait([
        _fetchUserInterests(),
        _fetchPopularEvents(),
        _fetchRecommendedEvents()
      ]);
    } catch (error) {
      print('Error during refresh: $error');
      if (mounted) {
        _showErrorSnackBar('Failed to refresh content');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingPopular = false;
          _isLoadingRecommended = false;
        });
      }
    }
  }

  void _onVerticalScroll() {
    // Check if we're near the end (within 2 full event cards)
    // Assuming each full event card height + padding is around 300
    if (!_isLoadingMoreRecommended &&
        _scrollController.position.maxScrollExtent - _scrollController.position.pixels <= 600) {
      _fetchRecommendedEvents();
    }
  }

  Future<void> _fetchUserInterests() async {
    try {
      final interests = await apiService.profileService.getUserInterests();
      setState(() {
        _hashtags = interests;
        _isLoadingHashtags = false;
      });
    } catch (error) {
      print('Error fetching user interests: $error');
      setState(() {
        _isLoadingHashtags = false;
      });
      _showErrorSnackBar('Failed to load interests');
    }
  }

  Future<void> _fetchPopularEvents() async {
    if (_isLoadingMorePopular || !_hasMorePopular) return;

    setState(() {
      _isLoadingMorePopular = true;
    });

    try {
      final response = await apiService.eventService.getUpcomingEvents(
        page: _popularPage,
        interest: _selectedInterest,
      );

      if (response.containsKey('results')) {
        final List<dynamic> results = response['results'];
        final bool hasNextPage = response['next'] != null;

        if (results.isEmpty) {
          if (_popularPage == 1 && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: Theme.of(context).colorScheme.secondary,
                content: Row(
                  children: [
                    const Icon(Icons.event, color: Colors.white),
                    const SizedBox(width: 8),
                    const Text('No popular events found'),
                  ],
                ),
              ),
            );
          }
          setState(() {
            _hasMorePopular = false;
            _isLoadingMorePopular = false;
            _isLoadingPopular = false;
          });
          return;
        }

        setState(() {
          if (_popularPage == 1) {
            _popularEvents = results.map((data) => Event.fromJson(data)).toList();
          } else {
            _popularEvents.addAll(
              results.map((data) => Event.fromJson(data)).toList(),
            );
          }
          _popularPage++;
          _isLoadingPopular = false;
          _isLoadingMorePopular = false;
          _hasMorePopular = hasNextPage;
        });
      }
    } catch (error) {
      print('Error fetching popular events: $error');
      if (mounted) {
        setState(() {
          _isLoadingPopular = false;
          _isLoadingMorePopular = false;
          _hasMorePopular = false;
        });
        _showErrorSnackBar('Failed to load popular events');
      }
    }
  }

  Future<void> _fetchRecommendedEvents() async {
    if (_isLoadingMoreRecommended || !_hasMoreRecommended) return;

    setState(() {
      _isLoadingMoreRecommended = true;
    });

    try {
      final response = await apiService.eventService.getRecommendedEvents(
        page: _recommendedPage,
        interest: _selectedInterest,
      );

      if (response.containsKey('results')) {
        final List<dynamic> results = response['results'];
        final bool hasNextPage = response['next'] != null;

        if (results.isEmpty) {
          if (_recommendedPage == 1 && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: Theme.of(context).colorScheme.secondary,
                content: Row(
                  children: [
                    const Icon(Icons.event_note, color: Colors.white),
                    const SizedBox(width: 8),
                    const Text('No recommended events found'),
                  ],
                ),
              ),
            );
          }
          setState(() {
            _hasMoreRecommended = false;
            _isLoadingMoreRecommended = false;
            _isLoadingRecommended = false;
          });
          return;
        }

        setState(() {
          if (_recommendedPage == 1) {
            _recommendedEvents = results.map((data) => Event.fromJson(data)).toList();
          } else {
            _recommendedEvents.addAll(
              results.map((data) => Event.fromJson(data)).toList(),
            );
          }
          _recommendedPage++;
          _isLoadingRecommended = false;
          _isLoadingMoreRecommended = false;
          _hasMoreRecommended = hasNextPage;
        });
      }
    } catch (error) {
      print('Error fetching recommended events: $error');
      if (mounted) {
        setState(() {
          _isLoadingRecommended = false;
          _isLoadingMoreRecommended = false;
          _hasMoreRecommended = false;
        });
        _showErrorSnackBar('Failed to load recommended events');
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        action: SnackBarAction(
          label: 'Retry',
          onPressed: _onRefresh,
        ),
      ),
    );
  }

  Future<void> _handleReminder(Event event) async {
    try {
      final response =
          await apiService.eventService.addOrRemoveFromRemindMe(event.pk);
      if (response['error'] != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              event.isInRemindMeList ? 'Reminder removed' : 'Reminder set',
            ),
          ),
        );
      }
    } catch (error) {
      print('Error toggling reminder: $error');
      _showErrorSnackBar('Failed to update reminder');
    }
  }

  void _onInterestSelected(String interest) {
    setState(() {
      if (_selectedInterest == interest) {
        _selectedInterest = null;
      } else {
        _selectedInterest = interest;
      }
      // Reset popular events
      _popularPage = 1;
      _popularEvents = [];
      _isLoadingPopular = true;
      _isLoadingMorePopular = false;
      
      // Reset recommended events
      _recommendedPage = 1;
      _recommendedEvents = [];
      _isLoadingRecommended = true;
      _isLoadingMoreRecommended = false;
    });
    
    // Fetch both lists with the new interest
    _fetchPopularEvents();
    _fetchRecommendedEvents();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverAppBar(
            floating: true,
            automaticallyImplyLeading: false,
            toolbarHeight: 55,
            backgroundColor: Theme.of(context).brightness == Brightness.light
                ? Colors.grey[100]
                : Colors.black,
            flexibleSpace: SizedBox(
              height: 55,
              child: _hashtags.isEmpty
                  ? _buildHashtagLoadingIndicator()
                  : SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      child: Row(
                        children: _hashtags.map((hashtag) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: HomeHashtagButton(
                              hashtag: hashtag.name,
                              isSelected: _selectedInterest == hashtag.name,
                              onPressed: () =>
                                  _onInterestSelected(hashtag.name),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
            ),
          ),

          // Popular Events Section
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Popular Events',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    ],
                  ),
                ),
                NotificationListener<ScrollNotification>(
                  onNotification: (scrollInfo) {
                    // For horizontal events list, check if we're within 1.5 cards of the end
                    // Assuming each event card width + padding is around 300
                    if (!_isLoadingMorePopular &&
                        scrollInfo.metrics.maxScrollExtent - scrollInfo.metrics.pixels <= 450) {
                      _fetchPopularEvents();
                    }
                    return true;
                  },
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: SizedBox(
                      height: 300,
                      child: _isLoadingPopular
                          ? ListView.builder(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: 3,
                              itemBuilder: (context, index) => ShimmerEventCard(),
                            )
                          : _popularEvents.isEmpty
                              ? Center(
                                  child: Text(
                                    'No popular events found',
                                    style: theme.textTheme.bodyLarge,
                                  ),
                                )
                              : _buildPopularEvents(),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Recommendations Section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Text(
                'Recommendations For Me',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
          ),

          // Recommended Events List
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: _isLoadingRecommended
                ? SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => const Padding(
                        padding: EdgeInsets.only(bottom: 16),
                        child: ShimmerFullEventCard(),
                      ),
                      childCount: 3,
                    ),
                  )
                : _recommendedEvents.isEmpty
                    ? SliverToBoxAdapter(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32.0),
                            child: Text(
                              'No recommended events found',
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          ),
                        ),
                      )
                    : SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            if (index == _recommendedEvents.length) {
                              return _isLoadingMoreRecommended
                                  ? const Padding(
                                      padding: EdgeInsets.only(bottom: 16),
                                      child: ShimmerFullEventCard(),
                                    )
                                  : const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: FullEventCard(
                                event: _recommendedEvents[index],
                                onTap: () {
                                  // Handle event tap
                                },
                                onToggleReminder: () =>
                                    _handleReminder(_recommendedEvents[index]),
                              ),
                            );
                          },
                          childCount: _recommendedEvents.length +
                              (_isLoadingMoreRecommended ? 1 : 0),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildHashtagLoadingIndicator() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: List.generate(
          5,
          (index) => const Padding(
            padding: EdgeInsets.only(right: 8),
            child: PlaceholderHashtagButton(),
          ),
        ),
      ),
    );
  }

  Widget _buildPopularEvents() {
    return NotificationListener<ScrollNotification>(
      onNotification: (scrollInfo) {
        // For horizontal events list, check if we're within 1.5 cards of the end
        // Assuming each event card width + padding is around 300
        if (!_isLoadingMorePopular &&
            scrollInfo.metrics.maxScrollExtent - scrollInfo.metrics.pixels <= 450) {
          _fetchPopularEvents();
        }
        return true;
      },
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _popularEvents.length + (_isLoadingMorePopular ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _popularEvents.length) {
            return ShimmerEventCard();
          }
          return EventCard(
            event: _popularEvents[index],
            onTap: () {
              // Handle event tap
            },
            onToggleReminder: () => _handleReminder(_popularEvents[index]),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
}
