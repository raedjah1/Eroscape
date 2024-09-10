import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/screens/authentication_screens/HashTagScreen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pov/widgets/navigation/bottom_navigation_bar.dart';
import 'package:pov/widgets/navigation/top_navigation_bar.dart';
import 'package:pov/services/api/api_integration_service.dart';
import '../../models/hashtag.dart';
import '../../widgets/hashtag/HomeHashtagButton.dart';
import '../../widgets/hashtag/PlaceholderHashtagButton.dart';
import 'package:pov/screens/spectator_screens/watch_vision_screen.dart';
import 'package:pov/models/visions.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  String? _profileImageUrl;
  List<HashTag> _hashtags = [];
  Set<int> _selectedHashtags = {}; // To track selected hashtags
  APIIntegrationService? apiService;
  Vision dummyVision = Vision(
    pk: 999,
    title: 'Dummy VR Vision',
    thumbnail: 'https://images.pexels.com/photos/10125984/pexels-photo-10125984.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
    description: 'This is a dummy VR vision for testing purposes.',
    views: 0,
    url: 'https://streams.bitmovin.com/cpoq8td100s5p8qimkog/manifest.m3u8',
    creator: Creator(
      pk: 1,
      subscriptionPrice: 0,
      totalLikes: 0,
      totalViews: 0,
      subscribers: 0,
      profilePicUrl: 'https://images.pexels.com/photos/3183143/pexels-photo-3183143.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
      coverPicUrl: 'https://images.pexels.com/photos/3183143/pexels-photo-3183143.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
      username: 'testcreator',
      bio: null,
      isVerified: false,
    ),
    likes: 0,
    interests: ['VR', 'Test'],
    live: false,
    aspectRatio: 'VR360',
    createdAt: DateTime.now(),
    stereoMapping: 'normal',
    isLocked: false,
  );

  @override
  void initState() {
    super.initState();
    _initializeServices();
    _fetchUserProfile();
    _fetchUserInterests();
  }

  void _initializeServices() {
    apiService = APIIntegrationService();
  }

  Future<void> _fetchUserProfile() async {
    print('Fetching user profile...');
    if (apiService != null) {
      final profileData = await apiService!.profileService.getUserProfile();
      if (profileData.containsKey('profile_picture_url')) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
            'profile_picture_url', profileData['profile_picture_url']);

        setState(() {
          _profileImageUrl = profileData['profile_picture_url'];
        });

        print('Profile Image URL fetched and saved: $_profileImageUrl');
      } else {
        print('Failed to fetch profile picture URL.');
      }
    } else {
      print('APIIntegrationService is not initialized.');
    }
  }

  Future<void> _fetchUserInterests() async {
    print('Fetching user interests...');
    if (apiService != null) {
      final interests = await apiService!.profileService.getUserInterests();
      setState(() {
        _hashtags = interests;
      });

      // if (_hashtags.isEmpty) {
      //   Navigator.of(context).pushReplacement(
      //     MaterialPageRoute(
      //       builder: (context) => HashtagScreen(
      //         apiService: apiService!,
      //       ),
      //     ),
      //   );
      // }

      print('User interests fetched: ${_hashtags.map((e) => e.name).toList()}');
    } else {
      print('APIIntegrationService is not initialized.');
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
        onSearchTap: () {
          print('Search tapped');
        },
        onNotificationsTap: () {
          print('Notifications tapped');
        },
        profileImageUrl: _profileImageUrl,
      ),
      body: Column(
        children: [
          _buildHashtagSection(),
          Expanded(child: _getBody(_currentIndex)),
        ],
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentIndex,
        onTabSelected: _onTabSelected,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => WatchVisionScreen(
                singleVision: dummyVision,
                enableRecommendations: false,
              ),
            ),
          );
        },
        child: Icon(Icons.play_arrow),
        tooltip: 'Test Watch Vision Screen',
      ),
    );
  }

  Widget _buildHashtagSection() {
    if (_hashtags.isEmpty) {
      // Display placeholder hashtags with a fade-in and fade-out effect
      return Column(
        children: [
          const SizedBox(height: 8), // Add a small gap
          Container(
            height: 35,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 5, // Number of placeholder hashtags
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: _buildAnimatedPlaceholder(),
                );
              },
            ),
          ),
        ],
      );
    }

    // Display actual hashtags once loaded
    return Column(
      children: [
        const SizedBox(height: 8), // Add a small gap
        Container(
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
                    print('Hashtag selected: ${hashtag.name}');
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAnimatedPlaceholder() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.5, end: 1.0),
      duration: const Duration(seconds: 1),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: PlaceholderHashtagButton(),
        );
      },
      onEnd: () {
        // Reverse the animation to create a fade-in and fade-out loop
        Future.delayed(const Duration(milliseconds: 500), () {
          setState(() {});
        });
      },
    );
  }

  Widget _getBody(int index) {
    switch (index) {
      case 0:
        print('Home tab selected');
        return Center(child: Text('Home Screen Content'));
      case 1:
        print('Discover tab selected');
        return Center(child: Text('Discover Content'));
      case 2:
        print('POV Highlights tab selected');
        return Center(child: Text('POV Highlights Content'));
      case 3:
        print('Subscriptions tab selected');
        return Center(child: Text('Subscriptions Content'));
      case 4:
        print('Events tab selected');
        return Center(child: Text('Events Content'));
      default:
        print('Default tab selected');
        return Center(child: Text('Home Screen Content'));
    }
  }
}
