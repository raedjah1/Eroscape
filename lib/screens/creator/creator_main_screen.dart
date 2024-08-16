import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/screens/creator/creator_pov_screen.dart';
import 'package:pov/screens/creator/creator_story_tree_page.dart';
import 'package:pov/screens/creator_screens/analytics_screen.dart';
import 'package:pov/screens/creator_screens/dashboard_screen.dart';
import 'package:pov/screens/creator_screens/my_calendar_screen.dart';
import 'package:pov/widgets/bottomsheets/create_bottomsheet.dart';
import 'package:pov/widgets/navigation/creator_bottom_navigation_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pov/widgets/navigation/top_navigation_bar.dart';
import 'package:pov/services/api/api_integration_service.dart'; // Ensure this import is added

class CreatorMainScreen extends StatefulWidget {
  @override
  _CreatorHomeScreenState createState() => _CreatorHomeScreenState();
}

class _CreatorHomeScreenState extends State<CreatorMainScreen> {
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
    apiService =
        APIIntegrationService(); // Replace with correct initialization if needed
  }

  Future<void> _fetchUserProfile() async {
    print('Fetching user profile...');
    if (apiService != null) {
      final profileData = await apiService!.profileService.getUserProfile();
      if (profileData.containsKey('profile_picture_url')) {
        // Save profile picture URL to SharedPreferences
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
      bottomNavigationBar: CreatorBottomNavBar(
        currentIndex: _currentIndex,
        onTabSelected: _onTabSelected,
        onActionPressed: () {
          showModalBottomSheet(
            context: context,
            backgroundColor: Colors.transparent,
            builder: (BuildContext context) {
              return CreateBottomSheet(
                onCreateVision: () {
                  // Handle create POV action
                  print('Creating POV');
                  // Navigate to CreatorPOVScreen with a demo creator
                  // Navigator.push(
                  //   context,
                    // MaterialPageRoute(
                    //   builder: (context) => CreatorPOVScreen(
                        // creator: Creator(
                        //   pk: 1,
                        //   username: "Mothuso Malunga",
                        //   profilePicUrl:
                        //       "https://images.pexels.com/photos/247322/pexels-photo-247322.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=2",
                        //   coverPicUrl:
                        //       "https://images.pexels.com/photos/14824329/pexels-photo-14824329.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=2",
                        //   bio:
                        //       "A professional DESIGNER/DEVELOPER with over 3 years of experience.",
                        //   subscribers: 1000000,
                        //   subscriptionPrice: 9.99,
                        //   isVerified: true,
                        // ),
                    //   ),
                    // ),
                  // );
                },
                onCreateInteractiveVision: () {
                  // Handle create vision action
                  print('Creating Vision');
                  Navigator.pop(context);

                  Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => StoryTreePage(),
                      ),
                    );
                },
                onCreateEvent: () {
                  // Handle create event action
                  print('Creating Event');
                  Navigator.pop(context);
                  // Navigate to Event creation screen or show another bottom sheet
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _getBody(int index) {
    switch (index) {
      case 0:
        print('Home tab selected');
        return DashboardScreen();
      case 1:
        print('Analytics tab selected');
        return Center(child: Text('Analytics Content'));
      case 2:
        print('POVs tab selected');
        return Center(child: Text('POVs Content'));
      case 3:
        print('Calendar tab selected');
        return MyCalendarScreen();
      default:
        print('Default tab selected');
        return Center(child: Text('Home Screen Content'));
    }
  }
}
