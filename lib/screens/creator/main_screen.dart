import 'dart:io';
import 'dart:async';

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
import 'package:pov/screens/profile_screens/upload_profile_picture_screen.dart';
import 'package:pov/screens/spectator_screens/activity_screen.dart';
import 'package:pov/screens/spectator_screens/search_screen.dart';
import 'package:pov/screens/authentication_screens/login_screen.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:pov/services/vision_upload_queue_service.dart';
import 'package:pov/widgets/bottomsheets/create_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/uploadqueue_bottomsheet.dart';
import 'package:pov/widgets/common/keep_alive_wrapper.dart';
import 'package:pov/widgets/navigation/creator_bottom_navigation_bar.dart';
import 'package:pov/widgets/navigation/top_navigation_bar.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CreatorMainScreen extends StatefulWidget {
  const CreatorMainScreen({super.key});

  @override
  _CreatorHomeScreenState createState() => _CreatorHomeScreenState();
}

class _CreatorHomeScreenState extends State<CreatorMainScreen> {
  int _currentIndex = 0;
  String _appBarTitle = 'Dashboard';
  late PageController _pageController;
  List<Vision> _encodingVisions = [];
  Timer? _banCheckTimer;

  @override
  void initState() {
    super.initState();

    // Check if we need to navigate to a specific tab
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      
      final RouteSettings? settings = ModalRoute.of(context)?.settings;
      if (settings != null && settings.arguments != null) {
        final Map<String, dynamic> args = settings.arguments as Map<String, dynamic>;
        final int? initialTabIndex = args['initialTabIndex'] as int?;
        if (initialTabIndex != null) {
          _onTabSelected(initialTabIndex);
        }
      }
    });

    _pageController = PageController(initialPage: _currentIndex);
    _fetchEncodingVisions();
    _startBanCheck();
    _checkUsername();
  }

  void _startBanCheck() {
    // Check immediately
    _checkBanStatus();
    
    // Then check every 5 minutes
    _banCheckTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      _checkBanStatus();
    });
  }

  Future<void> _checkBanStatus() async {
    if (!mounted) return;
    
    final visionProvider = Provider.of<VisionProvider>(context, listen: false);
    final isBanned = await visionProvider.checkBanStatus();
    
    if (isBanned && mounted) {
      final banDetails = visionProvider.banDetails;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return WillPopScope(
            onWillPop: () async => false,
            child: AlertDialog(
              title: const Text('Account Banned'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Reason: ${banDetails?['reason'] ?? 'No reason provided'}'),
                  if (banDetails?['banned_until'] != null)
                    Text('Banned until: ${banDetails?['banned_until']}'),
                  if (banDetails?['is_permanent'] == true)
                    const Text('This is a permanent ban'),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () async {
                    // Clear all user data
                    final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
                    await profileProvider.clearUserData();
                    
                    if (mounted) {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                          builder: (context) => const LoginScreen(),
                        ),
                        (route) => false,
                      );
                    }
                  },
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        },
      );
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

  void _checkUsername() {
    // Using addPostFrameCallback to ensure context is available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      
      final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
      final username = profileProvider.username;
      
      if (username != null && username.contains('@')) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => const UploadProfilePictureScreen(),
          ),
        );
      }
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
    _banCheckTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ProfileProvider>(
      builder: (context, profileProvider, child) {
        return Scaffold(
          appBar: TopNavigationBar(
            title: _appBarTitle,
            isCreatorMode: true,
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
            profileImageUrl: profileProvider.profilePicUrl,
          ),
          body: _getBody(_currentIndex),
          bottomNavigationBar: CreatorBottomNavBar(
            currentIndex: _currentIndex,
            onTabSelected: _onTabSelected,
            onActionPressed: () {
              showModalBottomSheet(
                context: context,
                backgroundColor: Colors.transparent,
                isScrollControlled: true,
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.9,
                ),
                builder: (BuildContext context) {
                  return SingleChildScrollView(
                    child: CreateBottomSheet(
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
                    ),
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
                  width: 56,
                  height: 56,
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
      },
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
