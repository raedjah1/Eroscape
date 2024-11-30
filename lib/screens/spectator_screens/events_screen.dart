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

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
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
    });
    await Future.wait([
      _fetchUserInterests(),
      _fetchPopularEvents(),
      _fetchRecommendedEvents()
    ]);
  }

  void _onScroll() {
    if (_scrollController.position.pixels ==
        _scrollController.position.maxScrollExtent) {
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
    if (_isLoadingMorePopular) return;

    setState(() {
      _isLoadingMorePopular = true;
    });

    try {
      final response = await apiService.eventService.getUpcomingEvents();

      if (response.containsKey('results')) {
        final List<dynamic> results = response['results'];
        setState(() {
          if (_popularPage == 1) {
            _popularEvents =
                results.map((data) => Event.fromJson(data)).toList();
          } else {
            _popularEvents.addAll(
              results.map((data) => Event.fromJson(data)).toList(),
            );
          }
          _popularPage++;
          _isLoadingPopular = false;
        });
      }
    } catch (error) {
      print('Error fetching popular events: $error');
      _showErrorSnackBar('Failed to load popular events');
    } finally {
      setState(() {
        _isLoadingMorePopular = false;
        _isLoadingPopular = false;
      });
    }
  }

  Future<void> _fetchRecommendedEvents() async {
    if (_isLoadingMoreRecommended) return;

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

        if (results.isEmpty) {
          setState(() {
            _isLoadingMoreRecommended = false;
          });
          return;
        }

        setState(() {
          if (_recommendedPage == 1) {
            _recommendedEvents =
                results.map((data) => Event.fromJson(data)).toList();
          } else {
            _recommendedEvents.addAll(
              results.map((data) => Event.fromJson(data)).toList(),
            );
          }
          _recommendedPage++;
          _isLoadingRecommended = false;
        });
      }
    } catch (error) {
      print('Error fetching recommended events: $error');
      _showErrorSnackBar('Failed to load recommended events');
    } finally {
      setState(() {
        _isLoadingMoreRecommended = false;
        _isLoadingRecommended = false;
      });
    }
  }

  void _showErrorSnackBar(String message) {
    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: colorScheme.error,
        content: Text(
          message,
          style: TextStyle(color: colorScheme.onError),
        ),
        action: SnackBarAction(
          label: 'Retry',
          textColor: colorScheme.onError,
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
        final colorScheme = Theme.of(context).colorScheme;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: colorScheme.error,
            content: Text(
              event.isInRemindMeList ? 'Reminder removed' : 'Reminder set',
              style: TextStyle(color: colorScheme.onError),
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
      _recommendedPage = 1;
      _recommendedEvents = [];
      _isLoadingRecommended = true;
    });
    _fetchRecommendedEvents();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      color: colorScheme.surface,
      child: RefreshIndicator(
        onRefresh: _onRefresh,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              floating: true,
              automaticallyImplyLeading: false,
              backgroundColor: colorScheme.surface,
              toolbarHeight: 55,
              flexibleSpace: Container(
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
              child: Container(
                color: colorScheme.surface,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Popular Events',
                            style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: SizedBox(
                        height: 320,
                        child: _isLoadingPopular
                            ? ListView.builder(
                                scrollDirection: Axis.horizontal,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                itemCount: 3,
                                itemBuilder: (context, index) =>
                                    ShimmerEventCard(),
                              )
                            : _popularEvents.isEmpty
                                ? Center(
                                    child: Text(
                                      'No popular events found',
                                      style: textTheme.bodyLarge?.copyWith(
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                  )
                                : ListView.builder(
                                    scrollDirection: Axis.horizontal,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16),
                                    itemCount: _popularEvents.length +
                                        (_isLoadingMorePopular ? 1 : 0),
                                    itemBuilder: (context, index) {
                                      if (index == _popularEvents.length) {
                                        return ShimmerEventCard();
                                      }
                                      return EventCard(
                                        event: _popularEvents[index],
                                        onTap: () {
                                          // Handle event tap
                                        },
                                        onToggleReminder: () => _handleReminder(
                                            _popularEvents[index]),
                                      );
                                    },
                                  ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Recommendations Section
            SliverToBoxAdapter(
              child: Container(
                color: colorScheme.surface,
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                child: Text(
                  'Recommendations For Me',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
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
                                style: textTheme.bodyLarge?.copyWith(
                                  color: colorScheme.onSurface,
                                ),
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
                                padding: const EdgeInsets.only(bottom: 16),
                                child: FullEventCard(
                                  event: _recommendedEvents[index],
                                  onTap: () {
                                    // Handle event tap
                                  },
                                  onToggleReminder: () => _handleReminder(
                                      _recommendedEvents[index]),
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
      ),
    );
  }

  Widget _buildHashtagLoadingIndicator() {
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: 5,
      itemBuilder: (context, index) => const Padding(
        padding: EdgeInsets.only(right: 8),
        child: PlaceholderHashtagButton(),
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
}
