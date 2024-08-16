import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pov/widgets/navigation/bottom_navigation_bar.dart';
import 'package:pov/widgets/navigation/top_navigation_bar.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:shimmer/shimmer.dart'; // For shimmer effect
import '../../models/hashtag.dart';
import '../../widgets/events/EventCard.dart';
import '../../widgets/events/ShimmerEventCard.dart';
import '../../widgets/hashtag/HomeHashtagButton.dart';
import '../../widgets/hashtag/PlaceholderHashtagButton.dart';
import '../../models/event.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  String? _profileImageUrl;
  List<HashTag> _hashtags = [];
  List<Event> _recommendedEvents = [];
  Set<int> _selectedHashtags = {}; // To track selected hashtags
  APIIntegrationService? apiService;

  @override
  void initState() {
    super.initState();
    _initializeServices();
    _fetchUserProfile();
    _fetchUserInterests();
    _fetchRecommendedEvents(); // Fetch recommended events on initialization
  }

  void _initializeServices() {
    apiService = APIIntegrationService();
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

  void _onTabSelected(int index) {
    setState(() {
      _currentIndex = index;
    });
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TopNavigationBar(
        title: 'Home',
        onSearchTap: () {},
        onNotificationsTap: () {},
        profileImageUrl: _profileImageUrl,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0), // Add horizontal padding for better UI
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 16.0), // Space between top navigation and hashtags
            _buildHashtagSection(),
            SizedBox(height: 16.0), // Space between hashtags and events
            _buildSectionTitle('Recommended Events'), // Add section title
            SizedBox(height: 8.0), // Space between title and events
            _buildRecommendedEventsSection(),
            Expanded(child: _getBody(_currentIndex)),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentIndex,
        onTabSelected: _onTabSelected,
      ),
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
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: PlaceholderHashtagButton(), // Use PlaceholderHashtagButton for loading state
          );
        },
      ),
    );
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

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }

  Widget _getBody(int index) {
    switch (index) {
      case 0:
        return Center(child: Text('Home Screen Content'));
      case 1:
        return Center(child: Text('Discover Content'));
      case 2:
        return Center(child: Text('POV Highlights Content'));
      case 3:
        return Center(child: Text('Subscriptions Content'));
      case 4:
        return Center(child: Text('Events Content'));
      default:
        return Center(child: Text('Home Screen Content'));
    }
  }
}
