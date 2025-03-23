import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pov/screens/spectator_screens/search_screen.dart';
import 'package:pov/screens/spectator_screens/watch_vision_screen.dart';
import 'package:pov/widgets/common/EmptyStateWidget.dart';
import 'package:pov/widgets/common/keep_alive_wrapper.dart';
import 'package:pov/widgets/common/localized_text.dart';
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
import '../../widgets/visions/ShimmerVisionCard.dart';
import 'events_screen.dart';
import 'highlights_screen.dart';
import 'discover_screen.dart';
import 'subscription_screen.dart';
import 'activity_screen.dart';
import '../../utils/app_state.dart';
import 'package:provider/provider.dart';
import '../../providers/ProfileProvider.dart';
import '../../providers/PaymentsProvider.dart';
import '../authentication_screens/HashTagScreen.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'dart:async';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/screens/authentication_screens/login_screen.dart';
import 'package:pov/screens/spectator_screens/watch_vision_screen.dart';
import '../../utils/app_strings.dart';
import '../../widgets/bottomsheets/create_bottomsheet.dart';
import '../../screens/creator/upload_vision.dart';
import '../../screens/creator/story_tree_page.dart';
import '../../screens/creator/schedule_event_form.dart';
import '../../widgets/network/NetworkErrorWidget.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  List<HashTag> _hashtags = [];
  List<Event> _recommendedEvents = [];
  List<Vision> _recommendedVisions = [];
  final Set<int> _selectedHashtags = {};
  late APIIntegrationService apiService;
  bool _isLoadingMoreVisions = false;
  int _currentPage = 1;
  late ScrollController _scrollController;
  bool _showHashtags = true;
  bool _isSearching = false;
  bool _isLoadingMoreEvents = false;
  int _eventsPage = 1;
  String? _selectedInterest;
  late PageController _pageController;
  Timer? _banCheckTimer;
  final List<String> _pageTitles = [
    AppStrings.home,
    AppStrings.discover,
    AppStrings.highlights,
    AppStrings.subscriptions,
    AppStrings.events
  ];
  bool _hasMoreEvents = true;
  bool _hasMoreVisions = true;
  bool _hasNetworkErrorEvents = false;
  String _errorMessageEvents = '';
  bool _hasNetworkErrorVisions = false;
  String _errorMessageVisions = '';
  bool _autoRetryScheduledVisions = false;
  bool _autoRetryScheduledEvents = false;

  void _openSearch() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SearchScreen(),
      ),
    );
  }

  void _closeSearch() {
    setState(() {
      _isSearching = false;
    });
  }

  void _showCreateBottomSheet() {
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
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const CreatorUploadVisionScreen(),
                ),
              );
            },
            onCreateInteractiveVision: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const StoryTreePage(),
                ),
              );
            },
            onCreateEvent: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ScheduleEventForm(),
                ),
              );
            },
            onCreateLive: () {
              Navigator.pop(context);
              // Handle live creation
            },
          ),
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
    _initializeServices();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    _initializeData();
    _startBanCheck();
  }

  void _initializeServices() async {
    apiService = APIIntegrationService();

    // Get FCM token and update it on the backend
    try {
      final messaging = FirebaseMessaging.instance;
      final fcmToken = await messaging.getToken();

      if (fcmToken != null) {
        final result = await apiService.profileService.updateFCMToken(fcmToken);

        if (!result['success']) {
          // Remove error snackbar
          print('Failed to update FCM token: ${result['message']}');
        }
      }
    } catch (e) {
      print('Error initializing FCM: $e');
      // Remove error snackbar
    }
  }

  Future<void> _initializeData() async {
    // Refresh credit balance when home screen opens
    try {
      final paymentsProvider = Provider.of<PaymentsProvider>(context, listen: false);
      paymentsProvider.refreshCreditBalance();

      final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
      profileProvider.refreshUserProfile();
    } catch (e) {
      print('Error refreshing credit balance: $e');
    }
    
    Future.wait([
      _fetchUserInterests(),
      _fetchRecommendedEvents(),
      _fetchRecommendedVisions(),
    ]);
  }

  Future<void> _refreshData() async {
    setState(() {
      _currentPage = 1;
      _eventsPage = 1;
      _recommendedEvents = [];
      _recommendedVisions = [];
      _isLoadingMoreEvents = false;
      _isLoadingMoreVisions = false;
      _hasMoreEvents = true;
      _hasMoreVisions = true;
      _hasNetworkErrorEvents = false;
      _hasNetworkErrorVisions = false;
    });
    
    _autoRetryScheduledVisions = false;
    _autoRetryScheduledEvents = false;
    
    try {
      await Future.wait([
        _fetchUserInterests(),
        _fetchRecommendedEvents(),
        _fetchRecommendedVisions(),
      ]);
    } catch (e) {
      print('Error during refresh: $e');
    }
  }

  void _onScroll() {
    // Only control hashtag visibility based on significant vertical scrolling
    if (_scrollController.position.userScrollDirection == ScrollDirection.forward) {
      setState(() {
        _showHashtags = true;
      });
    } else if (_scrollController.position.userScrollDirection == ScrollDirection.reverse) {
      // Only hide hashtags when we've scrolled significantly down the page
      if (_scrollController.offset > 200 && _showHashtags) {
        setState(() {
          _showHashtags = false;
        });
      }
    }
  }

  Future<void> _fetchUserInterests() async {
    try {
      final interests = await apiService.profileService.getUserInterests();

      if (mounted) {
        if (interests.isEmpty) {
          // Instead of showing a dialog, just log the error
          print('Error: No interests returned from API');
          return;
        }

        setState(() {
          _hashtags = interests;
        });
      }
    } catch (error) {
      print('Error fetching user interests: $error');
      // Remove error snackbar
    }
  }

  Future<void> _removeInterest(String interest) async {
    // Prevent removal if only 4 interests remain
    if (_hashtags.length <= 4) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(8),
            content: Row(
              children: [
                Icon(Icons.info_outline, color: Theme.of(context).colorScheme.onSurface, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'You need at least 4 interests',
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: Theme.of(context).colorScheme.surfaceVariant,
            duration: const Duration(seconds: 2),
          ),
        );
      }
      return;
    }

    try {
      // Store the hashtag for potential restoration
      final removedHashtag = _hashtags.firstWhere((hashtag) => hashtag.name == interest);
      final removedIndex = _hashtags.indexOf(removedHashtag);
      
      // Optimistically remove the hashtag from UI
      setState(() {
        _hashtags.removeWhere((hashtag) => hashtag.name == interest);
        
        // If the removed interest was the selected one, clear the filter
        if (_selectedInterest == interest) {
          _selectedInterest = null;
          _recommendedEvents = [];
          _recommendedVisions = [];
          _eventsPage = 1;
          _currentPage = 1;
          _hasMoreEvents = true;
          _hasMoreVisions = true;
          _fetchRecommendedEvents();
          _fetchRecommendedVisions();
        }
      });

      // Prepare API payload
      final payload = {
        'add_interests': [],
        'remove_interests': [interest]
      };

      // Call API to remove interest
      final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
      final success = await profileProvider.addRemoveInterest(payload);

      if (!success && mounted) {
        // Restore the hashtag in case of failure
        setState(() {
          if (removedIndex < _hashtags.length) {
            _hashtags.insert(removedIndex, removedHashtag);
          } else {
            _hashtags.add(removedHashtag);
          }
        });
        
        // Show error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(8),
            content: Row(
              children: [
                Icon(Icons.error_outline, color: Theme.of(context).colorScheme.onError, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Failed to remove #$interest',
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onError,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: Theme.of(context).colorScheme.error.withOpacity(0.9),
            duration: const Duration(seconds: 2),
          ),
        );
        return;
      }

      // Show success message with undo option
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(8),
            content: Row(
              children: [
                Icon(Icons.check_circle_outline, color: Theme.of(context).colorScheme.onSurface, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Removed #$interest',
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: Theme.of(context).colorScheme.surfaceVariant,
            duration: const Duration(seconds: 3),
            action: SnackBarAction(
              label: 'Undo',
              textColor: Theme.of(context).colorScheme.primary,
              onPressed: () {
                _addBackInterest(interest);
              },
            ),
          ),
        );
      }
    } catch (error) {
      print('Error removing interest: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(8),
            content: Row(
              children: [
                Icon(Icons.error_outline, color: Theme.of(context).colorScheme.onError, size:
                20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Error: Failed to remove interest',
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onError,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: Theme.of(context).colorScheme.error.withOpacity(0.9),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _addBackInterest(String interest) async {
    try {
      // Optimistic UI update - add interest back visually first
      final HashTag newHashtag = HashTag(name: interest);
      setState(() {
        if (!_hashtags.any((hashtag) => hashtag.name == interest)) {
          _hashtags.add(newHashtag);
        }
      });

      // Then update via API
      final payload = {
        'add_interests': [interest],
        'remove_interests': []
      };

      final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
      final success = await profileProvider.addRemoveInterest(payload);

      if (!success && mounted) {
        // Remove the interest again if API call failed
        setState(() {
          _hashtags.removeWhere((hashtag) => hashtag.name == interest);
        });
        
        // Show error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(8),
            content: Row(
              children: [
                Icon(Icons.error_outline, color: Theme.of(context).colorScheme.onError, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Failed to add #$interest back',
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onError,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: Theme.of(context).colorScheme.error.withOpacity(0.9),
            duration: const Duration(seconds: 2),
          ),
        );
      } else if (mounted) {
        // Success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(8),
            content: Row(
              children: [
                Icon(Icons.check_circle_outline, color: Theme.of(context).colorScheme.onSurface, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Added #$interest back',
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: Theme.of(context).colorScheme.surfaceVariant,
            duration: const Duration(seconds: 2),
          ),
        );
        
        // Refresh interests to get proper order and complete data
        _fetchUserInterests();
      }
    } catch (error) {
      print('Error adding back interest: $error');
    }
  }

  Future<void> _fetchRecommendedEvents() async {
    if (_isLoadingMoreEvents || !_hasMoreEvents) return;

    setState(() {
      _isLoadingMoreEvents = true;
      _hasNetworkErrorEvents = false; // Reset error state at the beginning of fetch
    });

    try {
      final response = await apiService.eventService.getRecommendedEvents(
        page: _eventsPage,
        interest: _selectedInterest,
      );

      if (!mounted) return;

      // Check if response indicates a true error condition
      if (response.containsKey('error') && response['error'] != null) {
        print('Server error fetching recommended events: ${response['message']}');
        
        // Check if this is a true network error or just a server notification about empty results
        if (response['message'] != null && (
            response['message'].toString().contains('network') || 
            response['message'].toString().contains('connection') ||
            response['message'].toString().contains('internet') ||
            response['message'].toString().contains('timeout')
          )) {
          // This is an actual network error
          setState(() {
            _hasNetworkErrorEvents = true;
            _errorMessageEvents = response['message'] ?? 'Failed to load events';
            _isLoadingMoreEvents = false;
          });
          // Don't show any additional error messages, NetworkErrorWidget will handle it
        } else {
          // This is just a notification that there are no events
          setState(() {
            _hasNetworkErrorEvents = false;
            _hasMoreEvents = false;
            _isLoadingMoreEvents = false;
          });
        }
        return;
      }

      // Normal response with results (empty or not)
      if (response.containsKey('results')) {
        final List<dynamic> results = response['results'];
        final bool hasNextPage = response['next'] != null;

        // Debug the response
        print('Recommended events response: ${results.length} events, hasNextPage: $hasNextPage');

        setState(() {
          if (_eventsPage == 1) {
            _recommendedEvents = results.map((data) => Event.fromJson(data)).toList();
          } else {
            _recommendedEvents.addAll(
              results.map((data) => Event.fromJson(data)).toList(),
            );
          }
          
          // If we got no results on the first page, mark that we have no more events
          if (results.isEmpty && _eventsPage == 1) {
            _hasMoreEvents = false;
          } else {
            _eventsPage++;
            _hasMoreEvents = hasNextPage;
          }
          
          _isLoadingMoreEvents = false;
        });
      } else {
        // Response doesn't contain results section - unexpected format
        print('Unexpected response format for events: $response');
        setState(() {
          // Do not set network error flag for unexpected format - just mark that there are no more events
          _hasMoreEvents = false;
          _isLoadingMoreEvents = false;
        });
      }
    } catch (error) {
      print('Error fetching recommended events: $error');
      
      // Check if this is a RangeError, which happens with empty results sometimes
      // This is not a network error - it's an empty result that's being processed incorrectly
      if (error.toString().contains('RangeError') || error.toString().contains('range')) {
        print('Caught RangeError in events - treating as empty results');
        setState(() {
          _hasMoreEvents = false;
          _isLoadingMoreEvents = false;
          // Important: Do NOT set network error flag for RangeErrors
        });
        return;
      }
      
      // This is a genuine network or unexpected error
      if (mounted) {
        setState(() {
          _hasNetworkErrorEvents = true;
          _errorMessageEvents = 'Network error: Failed to load events';
          _isLoadingMoreEvents = false;
        });
        // Don't show any additional error messages, NetworkErrorWidget will handle it
      }
    }
  }

  Future<void> _fetchRecommendedVisions() async {
    if (_isLoadingMoreVisions || !_hasMoreVisions) return;

    setState(() {
      _isLoadingMoreVisions = true;
      _hasNetworkErrorVisions = false; // Reset error state at beginning of fetch
    });

    try {
      // Use VisionProvider to get and store visions
      final visionProvider = Provider.of<VisionProvider>(context, listen: false);
      final visions = await visionProvider.getRecommendedVisions(
        page: _currentPage,
        interest: _selectedInterest
      );

      // Debug the response
      print('Recommended visions response: ${visions.length} visions for page $_currentPage');

      if (!mounted) return;
      
      setState(() {
        if (_currentPage == 1) {
          _recommendedVisions = visions;
        } else {
          // Add new visions, avoid duplicates
          for (var vision in visions) {
            if (!_recommendedVisions.any((v) => v.pk == vision.pk)) {
              _recommendedVisions.add(vision);
            }
          }
        }
        
        // If we got no visions on the first page, mark that we have no more visions
        if (visions.isEmpty && _currentPage == 1) {
          _hasMoreVisions = false;
        } else {
          _currentPage++;
          _hasMoreVisions = visions.isNotEmpty;
        }
        
        _isLoadingMoreVisions = false;
      });
    } catch (error) {
      // This is a genuine network or unexpected error, not just empty results
      final errorString = error.toString().toLowerCase();
      final isNetworkError = errorString.contains('network error') || 
                            errorString.contains('socket') ||
                            errorString.contains('connection') ||
                            errorString.contains('host lookup') ||
                            errorString.contains('dns');
      
      print('Error fetching recommended visions: $error');
      
      if (mounted) {
        setState(() {
          _hasNetworkErrorVisions = true;
          _errorMessageVisions = isNetworkError 
              ? 'Network error. Please check your connection and try again.'
              : 'Failed to load visions. Please try again later.';
          _isLoadingMoreVisions = false;
        });
        
        // If it's a network error, set up an automatic retry after a delay
        if (isNetworkError) {
          // Don't spam retries, limit to once every 30 seconds
          Future.delayed(const Duration(seconds: 30), () {
            if (mounted && _hasNetworkErrorVisions) {
              print('Auto-retrying vision fetch after network error');
              _fetchRecommendedVisions();
            }
          });
        }
      }
    }
  }

  void _onTabSelected(int index) {
    final wasHighlights = _currentIndex == 2;
    final isHighlights = index == 2;
    
    if (wasHighlights != isHighlights) {
      AppState.isHighlightsActive.value = isHighlights;
      
      // Force cleanup when leaving highlights
      if (wasHighlights) {
        _pageController.jumpToPage(index);
      }
    }

    _pageController.jumpToPage(index);
    setState(() => _currentIndex = index);
  }

  void _onInterestSelected(String interest) {
    setState(() {
      if (_selectedInterest == interest) {
        _selectedInterest = null;
      } else {
        _selectedInterest = interest;
      }
      _recommendedEvents = [];
      _recommendedVisions = [];
      _eventsPage = 1;
      _currentPage = 1;
      _hasMoreEvents = true;
      _hasMoreVisions = true;
    });
    _fetchRecommendedEvents();
    _fetchRecommendedVisions();
  }

  void _startBanCheck() {
    // Check immediately
    _checkBanStatus();

    // Then check every 5 minutes
    _banCheckTimer = Timer.periodic(const Duration(minutes: 30), (_) {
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
              title: LocalizedText(AppStrings.accountBanned),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LocalizedText(
                        '${AppStrings.reason}: ',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Expanded(
                        child: LocalizedText(
                          banDetails?['reason'] ?? AppStrings.noReasonProvided,
                        ),
                      ),
                    ],
                  ),
                  if (banDetails?['banned_until'] != null)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LocalizedText(
                          '${AppStrings.bannedUntil}: ',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Expanded(
                          child: Text(banDetails?['banned_until'] ?? ''),
                        ),
                      ],
                    ),
                  if (banDetails?['is_permanent'] == true)
                    LocalizedText(AppStrings.permanentBan),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () async {
                    // Clear all user data
                    final profileProvider =
                        Provider.of<ProfileProvider>(context, listen: false);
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
                  child: LocalizedText(AppStrings.ok),
                ),
              ],
            ),
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ProfileProvider>(
      builder: (context, profileProvider, child) {
        return Scaffold(
          appBar: _currentIndex == 2
              ? null
              : TopNavigationBar(
                  title: _pageTitles[_currentIndex],
                  onSearchTap: _openSearch,
                  onUploadTap: _showCreateBottomSheet,
                  onNotificationsTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ActivityScreen(),
                      ),
                    );
                  },
                  profileImageUrl: profileProvider.profilePicUrl,
                ),
          body: _getBody(_currentIndex),
          bottomNavigationBar: BottomNavBar(
            currentIndex: _currentIndex,
            onTabSelected: _onTabSelected,
          ),
        );
      },
    );
  }

  Widget _getBody(int index) {
    return PageView(
      physics: const NeverScrollableScrollPhysics(),
      controller: _pageController,
      onPageChanged: _onTabSelected,
      children: [
        KeepAliveWrapper(child: _buildHomeContent()),
        const KeepAliveWrapper(child: DiscoverScreen()),
        const KeepAliveWrapper(child: HighlightsScreen()),
        const KeepAliveWrapper(child: SubscriptionsScreen()),
        const KeepAliveWrapper(child: EventsScreen()),
      ],
    );
  }

  Widget _buildHomeContent() {
    // Check if there's a network error in either section
    bool hasNetworkError = (_hasNetworkErrorEvents && _errorMessageEvents.contains('Network')) || 
                           (_hasNetworkErrorVisions && _errorMessageVisions.contains('Network'));
    
    // Create a combined retry function that refreshes both sections
    void retryBothSections() {
      setState(() {
        _currentPage = 1;
        _eventsPage = 1;
        _recommendedEvents = [];
        _recommendedVisions = [];
        _isLoadingMoreEvents = false;
        _isLoadingMoreVisions = false;
        _hasMoreEvents = true;
        _hasMoreVisions = true;
        _hasNetworkErrorEvents = false;
        _hasNetworkErrorVisions = false;
      });
      _fetchRecommendedEvents();
      _fetchRecommendedVisions();
    }

    return RefreshIndicator(
      color: Theme.of(context).colorScheme.primary,
      backgroundColor: Theme.of(context).colorScheme.surface,
      onRefresh: _refreshData,
      child: hasNetworkError 
        // Show a single centralized network error widget if there's a network error
        ? Center(
            child: NetworkErrorWidget(
              onRetry: retryBothSections,
              message: "We're having trouble connecting to the network",
              title: 'Connection Error',
            ),
          )
        : NotificationListener<ScrollNotification>(
          onNotification: (ScrollNotification scrollInfo) {
            if (scrollInfo is ScrollUpdateNotification) {
              // Only handle vertical scrolling from the main CustomScrollView
              // Check if the notification is from the main scroll view, not the hashtag horizontal scroll
              if (scrollInfo.depth == 0) {
                // Handle hashtag visibility
                if (scrollInfo.metrics.pixels > 100) {
                  if (_showHashtags) {
                    setState(() => _showHashtags = false);
                  }
                } else {
                  if (!_showHashtags) {
                    setState(() => _showHashtags = true);
                  }
                }
              }

              // Handle vision pagination
              if (!_isLoadingMoreVisions &&
                  scrollInfo.metrics.maxScrollExtent - scrollInfo.metrics.pixels <= 600) {
                _fetchRecommendedVisions();
              }
            }
            return false; // Don't block parent scroll notifications for RefreshIndicator
          },
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(), // Ensure refresh works even when content is short
            slivers: [
              SliverToBoxAdapter(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: _showHashtags ? 55 : 0,
                  child: _hashtags.isEmpty
                      ? _buildHashtagLoadingIndicator()
                      : NotificationListener<ScrollNotification>(
                          // This prevents hashtag horizontal scroll from affecting main scroll behavior
                          onNotification: (ScrollNotification scrollInfo) => true,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                            child: Row(
                              children: [
                                ..._hashtags.map((hashtag) {
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: HomeHashtagButton(
                                      hashtag: hashtag.name,
                                      isSelected: _selectedInterest == hashtag.name,
                                      onPressed: () =>
                                          _onInterestSelected(hashtag.name),
                                      onDelete: (_) => _removeInterest(hashtag.name),
                                      forceDisableDelete: _hashtags.length <= 4,
                                    ),
                                  );
                                }).toList(),
                                // Add plus button at the end
                                GestureDetector(
                                  onTap: _onAddHashtagPressed,
                                  child: Padding(
                                    padding: const EdgeInsets.only(left: 4, right: 8),
                                    child: Icon(
                                      Icons.add,
                                      size: 24,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                ),
              ),
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          LocalizedText(
                            AppStrings.recommendedEvents,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          GestureDetector(
                            onTap: () {
                              // Navigate to Events tab instead of pushing a new screen
                              _onTabSelected(4); // 4 is the index of the Events tab
                            },
                            child: Text(
                              'See more',
                              style: TextStyle(
                                fontSize: 14,
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 300,
                      child: NotificationListener<ScrollNotification>(
                        onNotification: (ScrollNotification scrollInfo) {
                          // For horizontal events list, check if we're within 1.5 cards of the end
                          // Assuming each event card width + padding is around 300
                          if (!_isLoadingMoreEvents &&
                              scrollInfo.metrics.maxScrollExtent - scrollInfo.metrics.pixels <= 450) {
                            _fetchRecommendedEvents();
                          }
                          return true;
                        },
                        child: _recommendedEvents.isEmpty && !_isLoadingMoreEvents
                            ? Center(
                                child: EmptyStateWidget(
                                  icon: Icons.event_busy,
                                  message: 'No live events found',
                                  hashtag: _selectedInterest,
                                  secondaryMessage: _selectedInterest != null
                                      ? 'Try a different hashtag or check back later'
                                      : 'Check back later for upcoming live streams',
                                ),
                              )
                            : ListView.builder(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                itemCount: _recommendedEvents.length + (_isLoadingMoreEvents ? 1 : 0),
                                itemBuilder: (context, index) {
                                  if (index == _recommendedEvents.length) {
                                    return const ShimmerEventCard();
                                  }
                                  return EventCard(
                                    event: _recommendedEvents[index],
                                  );
                                },
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          LocalizedText(
                            AppStrings.recommendedVisions,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: _recommendedVisions.isEmpty && !_isLoadingMoreVisions
                    ? SliverToBoxAdapter(
                        child: Container(
                          height: 300,
                          child: Center(
                            child: EmptyStateWidget(
                              icon: Icons.videocam_off,
                              message: 'No visions found',
                              hashtag: _selectedInterest,
                              secondaryMessage: _selectedInterest != null
                                  ? 'Try a different hashtag or check back later'
                                  : 'Check back later for visions',
                            ),
                          ),
                        ),
                      )
                    : SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            if (index == _recommendedVisions.length) {
                              return _isLoadingMoreVisions
                                  ? const ShimmerVisionCard()
                                  : const SizedBox.shrink();
                            }
                            return VisionCard(
                              vision: _recommendedVisions[index],
                              onPressed: () {
                                // Move selected vision to top of list
                                final selectedVision = _recommendedVisions[index];
                                if(selectedVision.isInteractive) {
                                  print(jsonEncode(selectedVision.storyNodes));
                                }

                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => WatchVisionScreen(
                                      visions: [
                                        _recommendedVisions[index],
                                        ..._recommendedVisions.sublist(0, index),
                                        ..._recommendedVisions.sublist(index + 1),
                                      ],
                                      initialIndex: 0, // Start with the selected vision (now at index 0)
                                      enableChat: true,
                                      showControls: true,
                                      isActive: true,
                                      isRecommended: true,
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                          childCount: _recommendedVisions.length + (_isLoadingMoreVisions ? 1 : 0),
                        ),
                      ),
              ),
            ],
          ),
        ),
    );
  }

  Widget _buildHashtagLoadingIndicator() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          ...List.generate(
            5,
            (index) => const Padding(
              padding: EdgeInsets.only(right: 8),
              child: PlaceholderHashtagButton(),
            ),
          ),
          // Add plus button at the end
          GestureDetector(
            onTap: _onAddHashtagPressed,
            child: Padding(
              padding: const EdgeInsets.only(left: 4, right: 8),
              child: Icon(
                Icons.add,
                size: 24,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHashtagList() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          ..._hashtags.map((hashtag) {
            final isSelected = _selectedInterest == hashtag.name;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: HomeHashtagButton(
                hashtag: hashtag.name,
                isSelected: isSelected,
                onPressed: () => _onInterestSelected(hashtag.name),
                onDelete: (_) => _removeInterest(hashtag.name),
                forceDisableDelete: _hashtags.length <= 4,
              ),
            );
          }).toList(),
          // Add plus button at the end
          GestureDetector(
            onTap: _onAddHashtagPressed,
            child: Padding(
              padding: const EdgeInsets.only(left: 4, right: 8),
              child: Icon(
                Icons.add,
                size: 24,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ],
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

  @override
  void dispose() {
    _pageController.dispose();
    _scrollController.dispose();
    _banCheckTimer?.cancel();
    super.dispose();
  }

  // Helper method to create empty state UI for any section
  Widget _buildEmptyState({
    required IconData icon,
    required String message,
    String? hashtag,
    String? secondaryMessage,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 48,
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                    fontWeight: FontWeight.w500,
                  ),
              children: [
                TextSpan(text: '$message '),
                if (hashtag != null) ...[
                  const TextSpan(text: 'for '),
                  TextSpan(
                    text: '#$hashtag',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Text(
              secondaryMessage ?? 
                  (hashtag != null
                      ? 'Try a different hashtag or check back later'
                      : 'Check back later for new content'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                  ),
            ),
          ),
        ],
      ),
    );
  }

  void _setupVisionsAutoRetry() {
    if (_autoRetryScheduledVisions) return;
    
    if (!_hasNetworkErrorVisions) return;
    
    print('Setting up auto-retry for vision network errors in Home screen');
    _autoRetryScheduledVisions = true;
    
    Future.delayed(const Duration(seconds: 30), () {
      if (!mounted) return;
      
      _autoRetryScheduledVisions = false;
      
      if (_hasNetworkErrorVisions && mounted) {
        print('Auto-retrying vision fetch after network error');
        _fetchRecommendedVisions();
      }
    });
  }

  void _setupEventsAutoRetry() {
    if (_autoRetryScheduledEvents) return;
    
    if (!_hasNetworkErrorEvents) return;
    
    print('Setting up auto-retry for events network errors in Home screen');
    _autoRetryScheduledEvents = true;
    
    Future.delayed(const Duration(seconds: 30), () {
      if (!mounted) return;
      
      _autoRetryScheduledEvents = false;
      
      if (_hasNetworkErrorEvents && mounted) {
        print('Auto-retrying events fetch after network error');
        _fetchRecommendedEvents();
      }
    });
  }

  void _onAddHashtagPressed() {
    // This is a placeholder for future functionality
    print('Add hashtag button pressed');
    // You can implement the functionality later
  }
}
