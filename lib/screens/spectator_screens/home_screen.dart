import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pov/widgets/navigation/bottom_navigation_bar.dart';
import 'package:pov/widgets/navigation/top_navigation_bar.dart';
import 'package:pov/services/api/api_integration_service.dart'; // Ensure this import is added

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  String? _profileImageUrl;
  APIIntegrationService? apiService; // Reference to APIIntegrationService

  @override
  void initState() {
    super.initState();
    _initializeServices();
    _fetchUserProfile(); // Fetch the user profile on init
  }

  void _initializeServices() {
    // Initialize your APIIntegrationService here
    apiService = APIIntegrationService(); // Replace with correct initialization if needed
  }

  Future<void> _fetchUserProfile() async {
    print('Fetching user profile...');
    if (apiService != null) {
      final profileData = await apiService!.profileService.getUserProfile();
      if (profileData.containsKey('profile_picture_url')) {
        // Save profile picture URL to SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('profile_picture_url', profileData['profile_picture_url']);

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

  void _onTabSelected(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TopNavigationBar(
        title: 'Home',
        onSearchTap: () {
          // Handle search action
          print('Search tapped');
        },
        onNotificationsTap: () {
          // Handle notifications action
          print('Notifications tapped');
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
