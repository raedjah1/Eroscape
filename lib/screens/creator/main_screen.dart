import 'dart:io';

import 'package:flutter/material.dart';
import 'package:gauge_indicator/gauge_indicator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/screens/creator/creator_povs_screen.dart';
import 'package:pov/screens/creator/pov_screen.dart';
import 'package:pov/screens/creator/schedule_event_form.dart';
import 'package:pov/screens/creator/story_tree_page.dart';
import 'package:pov/screens/creator/upload_vision.dart';
import 'package:pov/screens/creator_screens/analytics_screen.dart';
import 'package:pov/screens/creator_screens/dashboard_screen.dart';
import 'package:pov/screens/creator_screens/my_calendar_screen.dart';
import 'package:pov/screens/spectator_screens/activity_screen.dart';
import 'package:pov/screens/spectator_screens/search_screen.dart';
import 'package:pov/widgets/bottomsheets/create_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/uploadqueue_bottomsheet.dart';
import 'package:pov/widgets/navigation/creator_bottom_navigation_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pov/widgets/navigation/top_navigation_bar.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:pov/services/vision_upload_queue_service.dart';
import 'package:provider/provider.dart';
import 'package:pov/widgets/common/keep_alive_wrapper.dart';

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
  late PageController _pageController;
  List<Vision> _encodingVisions = [];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
    _initializeServices();
    _fetchUserProfile();
    _fetchEncodingVisions();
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

  Future<void> _fetchEncodingVisions() async {
    final visionProvider = Provider.of<VisionProvider>(context, listen: false);
    final encodingVisions = await visionProvider.getEncodingVisions();

    print('Encoding visions main screen: ${encodingVisions}');

    setState(() {
      _encodingVisions = encodingVisions;
    });
  }

  void _onTabSelected(int index) {
    _pageController.jumpToPage(index);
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
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TopNavigationBar(
        title: _appBarTitle,
        
        onSearchTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const SearchScreen(),
            ),
          );
        },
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

                  Navigator.push(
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
          if (uploadService.uploadQueue.isNotEmpty || 
              uploadService.completedTasks.isNotEmpty ||
              _encodingVisions.isNotEmpty) {
            return Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Theme.of(context).colorScheme.primary,
              ),
              child: FloatingActionButton(
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (context) => UploadQueueBottomSheet(
                      encodingVisions: _encodingVisions,
                    ),
                  );
                },
                backgroundColor: Colors.transparent,
                elevation: 0,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.0, end: 1.0),
                  duration: const Duration(seconds: 1),
                  builder: (context, value, child) {
                    return ShaderMask(
                      shaderCallback: (Rect bounds) {
                        return LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [Colors.white, Colors.white.withOpacity(0.0)],
                          stops: [value - 0.1, value],
                        ).createShader(bounds);
                      },
                      child: const Icon(Icons.upload, color: Colors.white),
                    );
                  },
                ),
              ),
            );
          } else {
            return Container();
          }
        },
      ),
    );
  }

  Widget _getBody(int index) {
    return PageView(
      controller: _pageController,
      physics: const NeverScrollableScrollPhysics(),
      onPageChanged: _onTabSelected,
      children: [
        const KeepAliveWrapper(child: DashboardScreen()),
        const KeepAliveWrapper(child: AnalyticsScreen()),
        KeepAliveWrapper(
          child: Consumer<ProfileProvider>(
            builder: (context, profileProvider, _) {
              final creator = profileProvider.creator;
              if (creator != null) {
                return CreatorMyPOVScreen(creatorId: creator.pk);
              } else {
                return const Center(child: Text('Creator profile not loaded'));
              }
            },
          ),
        ),
        KeepAliveWrapper(child: MyCalendarScreen()),
      ],
    );
  }
}
