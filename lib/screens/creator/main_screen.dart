import 'package:flutter/material.dart';
import 'package:gauge_indicator/gauge_indicator.dart';
import 'package:pov/screens/creator/pov_screen.dart';
import 'package:pov/screens/creator/schedule_event_form.dart';
import 'package:pov/screens/creator/story_tree_page.dart';
import 'package:pov/screens/creator/upload_vision.dart';
import 'package:pov/screens/creator_screens/analytics_screen.dart';
import 'package:pov/screens/creator_screens/dashboard_screen.dart';
import 'package:pov/screens/creator_screens/my_calendar_screen.dart';
import 'package:pov/widgets/bottomsheets/create_bottomsheet.dart';
import 'package:pov/widgets/navigation/creator_bottom_navigation_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pov/widgets/navigation/top_navigation_bar.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:pov/services/vision_upload_queue_service.dart';
import 'package:provider/provider.dart';
import 'package:pov/widgets/bottomsheets/uploadqueue_bottomsheet.dart';

class CreatorMainScreen extends StatefulWidget {
  const CreatorMainScreen({super.key});

  @override
  _CreatorHomeScreenState createState() => _CreatorHomeScreenState();
}

class _CreatorHomeScreenState extends State<CreatorMainScreen> {
  int _currentIndex = 0;
  String? _profileImageUrl;
  APIIntegrationService? apiService;
  String _appBarTitle = 'Dashboard';

  @override
  void initState() {
    super.initState();
    _initializeServices();
    _fetchUserProfile();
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

  void _onTabSelected(int index) {
    setState(() {
      _currentIndex = index;
      switch (index) {
        case 0:
          _appBarTitle = 'Dashboard';
          break;
        case 1:
          _appBarTitle = 'Analytics';
          break;
        case 2:
          _appBarTitle = 'My POVs';
          break;
        case 3:
          _appBarTitle = 'My Calendar';
          break;
        default:
          _appBarTitle = 'Dashboard';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TopNavigationBar(
        title: _appBarTitle,
        
        onSearchTap: () {
          print('Search tapped');
        },
        onNotificationsTap: () {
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
                  print('Creating POV');
                  Navigator.pop(context);

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const CreatorUploadVisionScreen(),
                    ),
                  );
                },
                onCreateInteractiveVision: () {
                  print('Creating Vision');
                  Navigator.pop(context);

                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const StoryTreePage(),
                    ),
                  );
                },
                onCreateEvent: () {
                  print('Creating Event');
                  Navigator.pop(context);
                  
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ScheduleEventForm(),
                    ),
                  );
                },
                onCreateLive: () {
                  print('Creating Live');
                  Navigator.pop(context);
                  
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const CreatorPOVScreen(),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
      floatingActionButton: Consumer<VisionUploadQueueService>(
        builder: (context, uploadService, child) {
          if (uploadService.uploadQueue.isNotEmpty) {
            final progress = uploadService.uploadQueue.first.progress;
            
            return Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Theme.of(context).colorScheme.tertiary,
              ),
              child: AnimatedRadialGauge(
                duration: const Duration(milliseconds: 500),
                value: progress.toDouble(),
                axis: GaugeAxis(
                  min: 0,
                  max: 100,
                  degrees: 360,
                  style: const GaugeAxisStyle(
                    thickness: 8,
                    background: Color(0xFFD9DEEB),
                    segmentSpacing: 1,
                  ),
                  progressBar: GaugeProgressBar.rounded(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  pointer: null
                ),
                builder: (context, child, value) => FloatingActionButton(
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (context) => const UploadQueueBottomSheet(),
                    );
                  },
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  child: const Icon(Icons.upload),
                ),
              ),
            );
          }
          return const SizedBox.shrink();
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
        return const AnalyticsScreen();
      case 2:
        print('POVs tab selected');
        return const Center(child: Text('POVs Content'));
      case 3:
        print('Calendar tab selected');
        return MyCalendarScreen();
      default:
        print('Default tab selected');
        return const Center(child: Text('Home Screen Content'));
    }
  }
}
