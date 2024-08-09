import 'package:flutter/material.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:pov/widgets/navigation/bottom_navigation_bar.dart'; // Import your BottomNavBar
import 'package:pov/widgets/navigation/top_navigation_bar.dart'; // Import your TopNavigationBar

class HomeScreen extends StatefulWidget {
  final APIIntegrationService apiService;

  const HomeScreen({Key? key, required this.apiService}) : super(key: key);

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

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
