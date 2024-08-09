import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:pov/widgets/navigation/bottom_navigation_bar.dart';
import 'package:pov/widgets/navigation/top_navigation_bar.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  String? _profileImageUrl;

  @override
  void initState() {
    super.initState();
    _loadProfileImage();
  }

  Future<void> _loadProfileImage() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      _profileImageUrl = prefs.getString('profile_picture_url');
      print(prefs.getString('profile_picture_url'));
    });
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
        },
        onNotificationsTap: () {
          // Handle notifications action
        },
        onProfileTap: () {
          // Handle profile action
        },
        profileImageUrl: _profileImageUrl, // Pass the profile image URL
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

