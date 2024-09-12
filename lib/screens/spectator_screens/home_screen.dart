import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pov/screens/spectator_screens/watch_vision_screen.dart';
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
  APIIntegrationService? apiService;
  bool _isLoadingMoreVisions = false;
  int _currentPage = 1;
  late ScrollController _scrollController;
  bool _showHashtags = true;
  bool _isSearching = false; // Track search overlay state

  void _openSearch() {
    setState(() {
      _isSearching = true;
    });
  }

  void _closeSearch() {
    setState(() {
      _isSearching = false;
    });
  }


  @override
  void initState() {
    super.initState();
    _initializeServices();
    _fetchUserProfile();
    _fetchUserInterests();
    _fetchRecommendedEvents(); // Fetch recommended events on initialization
    _fetchRecommendedVisions(); // Fetch recommended visions on initialization

    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
  }

  void _initializeServices() {
    apiService = APIIntegrationService();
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
    if (apiService != null) {
      final profileData = await apiService!.profileService.getUserProfile();
      if (profileData.containsKey('profile_picture_url')) {
        setState(() {
          _profileImageUrl = profileData['profile_picture_url'];
        });
      }
    }
  }

  Future<void> _fetchUserInterests() async {
    if (apiService != null) {
      final interests = await apiService!.profileService.getUserInterests();
      setState(() {
        _hashtags = interests;
      });
    }
  }

  Future<void> _fetchRecommendedEvents() async {
    if (apiService != null) {
      try {
        final response = await apiService!.eventService.getRecommendedEvents();
        if (response.containsKey('results')) {
          setState(() {
            _recommendedEvents = (response['results'] as List)
                .map((data) => Event.fromJson(data))
                .toList();
          });
        }
      } catch (error) {
        print('Error fetching recommended events: $error');
      }
    }
  }

  Future<void> _fetchRecommendedVisions() async {
    if (_isLoadingMoreVisions) return;

    setState(() {
      _isLoadingMoreVisions = true;
    });

    if (apiService != null) {
      try {
        final response = await apiService!.visionService.getRecommendedVisions(page: _currentPage);

        // Check if response is null or doesn't contain the expected keys
        if (!response.containsKey('results')) {
          throw Exception('Invalid response format or empty response.');
        }

        final List<dynamic> results = response['results'];

        // Check if the 'results' key contains a list and the list is not empty
        if (results.isEmpty) {
          setState(() {
            _isLoadingMoreVisions = false; // Stop loading more if no more data
          });
          return;
        }

        // Parse and add the visions to the list
        setState(() {
          _recommendedVisions.addAll(
            results.map((data) => Vision.fromJson(data)).toList(),
          );
          _currentPage++; // Increment the page count for the next fetch
        });
      } catch (error) {
        // Handle errors more gracefully by showing an error message or retry option
        print('Error fetching recommended visions: $error');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to load visions. Please try again.'),
          ),
        );
      } finally {
        setState(() {
          _isLoadingMoreVisions = false; // Ensure the loading flag is reset
        });
      }
    } else {
      setState(() {
        _isLoadingMoreVisions = false; // Reset the loading flag if API service is null
      });
      print('API service is not initialized.');
    }
  }

  void _onTabSelected(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          appBar: TopNavigationBar(
            title: 'POV',
            onSearchTap: _openSearch, // Link to your search functionality
            onNotificationsTap: () {}, // Handle notifications
            profileImageUrl: _profileImageUrl, // Pass profile image URL
          ),
          body: _getBody(_currentIndex),
          bottomNavigationBar: BottomNavBar(
            currentIndex: _currentIndex,
            onTabSelected: _onTabSelected,
          ),
        ),
        if (_isSearching) SearchBarOverlay(onClose: _closeSearch), // Show search overlay
      ],
    );
  }
  Widget _getBody(int index) {
    switch (index) {
      case 0:
        return _buildHomeContent(); // The current home content you have in this file
      case 1:
        return DiscoverScreen(); // Replace with your DiscoverScreen widget
      case 2:
        return HighlightsScreen(); // Replace with your HighlightsScreen widget
      case 3:
        return SubscriptionsScreen(); // Correctly reference your SubscriptionsScreen widget
      case 4:
        return EventsScreen(); // Replace with your EventsScreen widget
      default:
        return _buildHomeContent(); // Default to home content
    }
  }

  Widget _buildHomeContent() {
    return CustomScrollView(
      controller: _scrollController,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16.0),
              _showHashtags ? _buildHashtagSection() : Container(), // Conditionally show hashtags
              const SizedBox(height: 16.0),
              _buildSectionTitle('Recommended Events'), // Add section title
              const SizedBox(height: 8.0), // Space between title and events
              _buildRecommendedEventsSection(),
              const SizedBox(height: 16.0),
              _buildSectionTitle('Recommended Visions'), // Add section title for visions
              const SizedBox(height: 8.0),
            ],
          ),
          )
        ),
        SliverFillRemaining(
          hasScrollBody: true,
          child: _buildRecommendedVisionsSection(),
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
    return SizedBox(
      height: 35,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: 5, // Number of placeholder hashtags
        itemBuilder: (context, index) {
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.0),
            child: PlaceholderHashtagButton(), // Use PlaceholderHashtagButton for loading state
          );
        },
      ),
    );
  }

  void _toggleHashtagSelection(int index) {
    setState(() {
      if (_selectedHashtags.contains(index)) {
        _selectedHashtags.remove(index);
      } else {
        _selectedHashtags.add(index);
      }
    });
  }

  Widget _buildHashtagList() {
    return Container(
      height: 35,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _hashtags.length,
        itemBuilder: (context, index) {
          final hashtag = _hashtags[index];
          final isSelected = _selectedHashtags.contains(index);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: HomeHashtagButton(
              hashtag: hashtag.name,
              isSelected: isSelected,
              onPressed: () {
                _toggleHashtagSelection(index);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildRecommendedEventsSection() {
    if (_recommendedEvents.isEmpty) {
      return SizedBox(
        height: 250.0, // Adjust height based on the card size
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: 5, // Show 5 placeholders
          itemBuilder: (context, index) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: ShimmerEventCard(), // Use the updated ShimmerEventCard
            );
          },
        ),
      );
    }

    return SizedBox(
      height: 250.0, // Adjust height based on the card size
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _recommendedEvents.length,
        itemBuilder: (context, index) {
          final event = _recommendedEvents[index];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: EventCard(
              event: event,
              onTap: () {
                print('Event tapped: ${event.description}');
              },
              onToggleReminder: () {
                print('Reminder toggled for event: ${event.description}');
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildRecommendedVisionsSection() {
    if (_recommendedVisions.isEmpty) {
      return ListView.builder(
        itemCount: 5, // Show 5 placeholders while loading
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: ShimmerVisionCard(), // Use ShimmerVisionCard while loading
          );
        },
      );
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification scrollInfo) {
        if (scrollInfo.metrics.pixels ==
            scrollInfo.metrics.maxScrollExtent &&
            !_isLoadingMoreVisions) {
          _fetchRecommendedVisions(); // Load more visions when reaching the bottom
        }
        return false;
      },
      child: ListView.builder(
        itemCount: _recommendedVisions.length,
        itemBuilder: (context, index) {
          final vision = _recommendedVisions[index];
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: VisionCard(
              vision: vision,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => WatchVisionScreen(
                      singleVision: vision,
                      enableRecommendations: true,
                    ),
                  ),
                );
              },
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
}


