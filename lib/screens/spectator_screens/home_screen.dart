import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pov/screens/spectator_screens/search_screen.dart';
import 'package:pov/screens/spectator_screens/watch_vision_screen.dart';
import 'package:pov/widgets/common/keep_alive_wrapper.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pov/widgets/navigation/bottom_navigation_bar.dart';
import 'package:pov/widgets/navigation/top_navigation_bar.dart';
import 'package:pov/services/api/api_integration_service.dart';
import '../../models/hashtag.dart';
import '../../models/visions.dart';
import '../../widgets/events/EventCard.dart';
import '../../widgets/events/ShimmerEventCard.dart';
import '../../widgets/hashtag/HomeHashtagButton.dart';
import '../../widgets/hashtag/PlaceholderHashtagButton.dart';
import '../../models/event.dart';
import '../../widgets/searching/SearchBarOverlay.dart';
import '../../widgets/visions/VisionCard.dart';
import '../../widgets/visions/ShimmerVisionCard.dart'; // Import the ShimmerVisionCard
import 'events_screen.dart';
import 'highlights_screen.dart';
import 'discover_screen.dart';
import 'subscription_screen.dart';
import 'activity_screen.dart';
import '../../utils/app_state.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  String? _profileImageUrl;
  List<HashTag> _hashtags = [];
  List<Event> _recommendedEvents = [];
  List<Vision> _recommendedVisions = []; // List to store recommended visions
  Set<int> _selectedHashtags = {}; // To track selected hashtags
  late APIIntegrationService apiService; // Make it late and non-nullable
  bool _isLoadingMoreVisions = false;
  int _currentPage = 1;
  late ScrollController _scrollController;
  bool _showHashtags = true;
  bool _isSearching = false; // Track search overlay state
  bool _isLoadingMoreEvents = false;
  int _eventsPage = 1;
  String? _selectedInterest;
  late PageController _pageController;
  final List<String> _pageTitles = [
    'Home',
    'Discover', 
    'Highlights',
    'Subscriptions',
    'Events'
  ];

  void _openSearch() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SearchScreen(),
      ),
    );
  }

  void _closeSearch() {
    setState(() {
      _isSearching = false;
    });
  }


  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
    _initializeServices();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    _initializeData();
  }

  void _initializeServices() async {
    // Initialize the API service
    apiService = APIIntegrationService();
  }

  Future<void> _initializeData() async {
    // Wait a bit to ensure API service is initialized
    await Future.delayed(Duration(milliseconds: 100));
    await Future.wait([
      _fetchUserProfile(),
      _fetchUserInterests(),
      _fetchRecommendedEvents(),
      _fetchRecommendedVisions(),
    ]);
  }

  void _onScroll() {
    if (_scrollController.position.userScrollDirection == ScrollDirection.forward) {
      // User is scrolling up
      setState(() {
        _showHashtags = true;
      });
    } else if (_scrollController.position.userScrollDirection == ScrollDirection.reverse) {
      // User is scrolling down
      if (_scrollController.offset > 200) { // Adjust this value based on when you want the hashtags to hide
        setState(() {
          _showHashtags = false;
        });
      }
    }
  }

  Future<void> _fetchUserProfile() async {
    try {
      final profileData = await apiService.profileService.getUserProfile();
      if (profileData.containsKey('profile_picture_url')) {
        setState(() {
          _profileImageUrl = profileData['profile_picture_url'];
        });
      }
    } catch (error) {
      print('Error fetching user profile: $error');
    }
  }

  Future<void> _fetchUserInterests() async {
    try {
      final interests = await apiService.profileService.getUserInterests();
      if (mounted) {
        setState(() {
          _hashtags = interests;
        });
      }
    } catch (error) {
      print('Error fetching user interests: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to load interests. Please try again later.'),
          ),
        );
      }
    }
  }

  Future<void> _fetchRecommendedEvents() async {
    if (_isLoadingMoreEvents) return;

    setState(() {
      _isLoadingMoreEvents = true;
    });

    try {
      final response = await apiService.eventService.getRecommendedEvents(
        page: _eventsPage,
        interest: _selectedInterest,
      );

      if (response.containsKey('results')) {
        setState(() {
          if (_eventsPage == 1) {
            _recommendedEvents = (response['results'] as List)
                .map((data) => Event.fromJson(data))
                .toList();
          } else {
            _recommendedEvents.addAll(
              (response['results'] as List)
                  .map((data) => Event.fromJson(data))
                  .toList(),
            );
          }
          _eventsPage++;
        });
      }
    } catch (error) {
      print('Error fetching recommended events: $error');
    } finally {
      setState(() {
        _isLoadingMoreEvents = false;
      });
    }
  }

  Future<void> _fetchRecommendedVisions() async {
    if (_isLoadingMoreVisions) return;

    setState(() {
      _isLoadingMoreVisions = true;
    });

    try {
      final response = await apiService.visionService.getRecommendedVisions(
        page: _currentPage,
        interest: _selectedInterest,
      );

      if (!response.containsKey('results')) {
        throw Exception('Invalid response format or empty response.');
      }

      final List<dynamic> results = response['results'];

      if (results.isEmpty) {
        setState(() {
          _isLoadingMoreVisions = false;
        });
        return;
      }

      setState(() {
        if (_currentPage == 1) {
          _recommendedVisions = results.map((data) => Vision.fromJson(data)).toList();
        } else {
          _recommendedVisions.addAll(
            results.map((data) => Vision.fromJson(data)).toList(),
          );
        }
        _currentPage++;
      });
    } catch (error) {
      print('Error fetching recommended visions: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to load visions. Please try again.'),
        ),
      );
    } finally {
      setState(() {
        _isLoadingMoreVisions = false;
      });
    }
  }

  void _onTabSelected(int index) {
    // Update the ValueNotifier based on whether the Highlights tab is active
    AppState.isHighlightsActive.value = (index == 2); // Assuming Highlights is at index 2

    _pageController.jumpToPage(index);
    setState(() {
      _currentIndex = index;
    });
  }

  void _onInterestSelected(String interest) {
    setState(() {
      if (_selectedInterest == interest) {
        _selectedInterest = null;
      } else {
        _selectedInterest = interest;
      }
      // Reset data
      _recommendedEvents = [];
      _recommendedVisions = [];
      _eventsPage = 1;
      _currentPage = 1;
    });
    // Fetch filtered data
    _fetchRecommendedEvents();
    _fetchRecommendedVisions();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _currentIndex == 2 ? null : TopNavigationBar(
        title: _pageTitles[_currentIndex],
        onSearchTap: _openSearch,
        onNotificationsTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ActivityScreen(),
            ),
          );
        },
        profileImageUrl: _profileImageUrl,
      ),
      body: _getBody(_currentIndex),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentIndex,
        onTabSelected: _onTabSelected,
      ),
    );
  }

  Widget _getBody(int index) {
    return PageView(
      physics: const NeverScrollableScrollPhysics(), // Disable swiping
      controller: _pageController,
      onPageChanged: _onTabSelected,
      children: [
        KeepAliveWrapper(child: _buildHomeContent()),
        KeepAliveWrapper(child: DiscoverScreen()),
        KeepAliveWrapper(child: HighlightsScreen()),
        KeepAliveWrapper(child: SubscriptionsScreen()),
        KeepAliveWrapper(child: EventsScreen()),
      ],
    );
  }

  Widget _buildHomeContent() {
    return CustomScrollView(
      controller: _scrollController,
      slivers: [
        // Hashtag Section
        SliverToBoxAdapter(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: _showHashtags ? 55 : 0, // Include padding in height
            child: _hashtags.isEmpty
                ? _buildHashtagLoadingIndicator() // Show loading indicator while fetching
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: Row(
                      children: _hashtags.map((hashtag) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: HomeHashtagButton(
                            hashtag: hashtag.name,
                            isSelected: _selectedInterest == hashtag.name,
                            onPressed: () => _onInterestSelected(hashtag.name),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
          ),
        ),
        // Events Section
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Recommended Events',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 320, // Adjust based on your card height
                child: NotificationListener<ScrollNotification>(
                  onNotification: (ScrollNotification scrollInfo) {
                    if (!_isLoadingMoreEvents &&
                        scrollInfo.metrics.pixels ==
                            scrollInfo.metrics.maxScrollExtent) {
                      _fetchRecommendedEvents();
                    }
                    return true;
                  },
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _recommendedEvents.length + 1,
                    itemBuilder: (context, index) {
                      if (index == _recommendedEvents.length) {
                        return _isLoadingMoreEvents
                            ? ShimmerEventCard()
                            : const SizedBox.shrink();
                      }
                      return EventCard(
                        event: _recommendedEvents[index],
                        onTap: () {},
                        onToggleReminder: () {},
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Recommended Visions',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
        // Visions Section
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                if (index == _recommendedVisions.length) {
                  return _isLoadingMoreVisions
                      ? ShimmerVisionCard()
                      : const SizedBox.shrink();
                }
                return VisionCard(
                  vision: _recommendedVisions[index],
                  onPressed: () {
                    // Navigate to vision details
                  },
                );
              },
              childCount: _recommendedVisions.length + 1,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHashtagSection() {
    if (_hashtags.isEmpty) {
      return _buildHashtagLoadingIndicator();
    }
    return _buildHashtagList();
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

  void _toggleHashtagSelection(int index) {
    final hashtag = _hashtags[index];
    setState(() {
      if (_selectedInterest == hashtag.name) {
        _selectedInterest = null;
      } else {
        _selectedInterest = hashtag.name;
      }
      // Reset data for new filter
      _recommendedEvents = [];
      _recommendedVisions = [];
      _eventsPage = 1;
      _currentPage = 1;
    });
    // Fetch filtered data
    _fetchRecommendedEvents();
    _fetchRecommendedVisions();
  }

  Widget _buildHashtagList() {
    return Container(
      height: 35,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _hashtags.length,
        itemBuilder: (context, index) {
          final hashtag = _hashtags[index];
          final isSelected = _selectedInterest == hashtag.name;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: HomeHashtagButton(
              hashtag: hashtag.name,
              isSelected: isSelected,
              onPressed: () => _toggleHashtagSelection(index),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
