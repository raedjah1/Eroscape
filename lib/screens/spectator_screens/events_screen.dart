import 'package:flutter/material.dart';
import 'package:pov/models/event.dart';
import 'package:pov/models/hashtag.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';
import 'package:pov/widgets/events/EventCard.dart';
import 'package:pov/widgets/events/FullEventCard.dart';
import 'package:pov/widgets/events/ShimmerEventCard.dart';
import 'package:pov/widgets/events/ShimmerFullEventCard.dart';
import 'package:pov/widgets/hashtag/HomeHashtagButton.dart';
import 'package:pov/widgets/hashtag/PlaceholderHashtagButton.dart';
import 'package:provider/provider.dart';
import 'package:pov/utils/app_localizations.dart';
import 'package:pov/widgets/network/NetworkErrorWidget.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  _EventsScreenState createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  List<Event> _popularEvents = [];
  List<Event> _recommendedEvents = [];
  List<HashTag> _hashtags = [];
  bool _isLoadingHashtags = true;
  bool _isLoadingPopular = true;
  bool _isLoadingMorePopular = false;
  bool _isLoadingRecommended = true;
  bool _isLoadingMoreRecommended = false;
  String? _selectedInterest;
  late ScrollController _scrollController;
  late APIIntegrationService apiService;
  int _popularPage = 1;
  int _recommendedPage = 1;
  final bool _showHashtags = true;
  bool _hasMorePopular = true;
  bool _hasMoreRecommended = true;
  bool _isFilteringInProgress = false;
  bool _hasNetworkErrorRecommended = false;
  String _errorMessageRecommended = '';
  bool _hasNetworkErrorPopular = false;
  String _errorMessagePopular = '';
  bool _autoRetryScheduled = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onVerticalScroll);
    apiService = Provider.of<APIIntegrationService>(context, listen: false);
    _initializeData();
  }

  void _initializeData() {
    _fetchUserInterests();
    _fetchPopularEvents();
    _fetchRecommendedEvents();
  }

  Future<void> _onRefresh() async {
    setState(() {
      _popularPage = 1;
      _recommendedPage = 1;
      _popularEvents = [];
      _recommendedEvents = [];
      _isLoadingPopular = true;
      _isLoadingRecommended = true;
      _isLoadingMorePopular = false;
      _isLoadingMoreRecommended = false;
      _hasMorePopular = true;
      _hasMoreRecommended = true;
      _isFilteringInProgress = false;
    });

    try {
      // Wait for all fetches to complete
      await Future.wait([
        _fetchUserInterests(),
        _fetchPopularEvents(),
        _fetchRecommendedEvents()
      ]);
    } catch (error) {
      print('Error during refresh: $error');
      // Remove snackbar notification since we don't want it
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingPopular = false;
          _isLoadingRecommended = false;
        });
      }
    }
  }

  void _onVerticalScroll() {
    // Check if we're near the end (within 2 full event cards)
    // Assuming each full event card height + padding is around 300
    if (!_isLoadingMoreRecommended &&
        _scrollController.position.maxScrollExtent - _scrollController.position.pixels <= 600) {
      _fetchRecommendedEvents();
    }
  }

  Future<void> _fetchUserInterests() async {
    try {
      final interests = await apiService.profileService.getUserInterests();
      setState(() {
        _hashtags = interests;
        _isLoadingHashtags = false;
      });
    } catch (error) {
      print('Error fetching user interests: $error');
      setState(() {
        _isLoadingHashtags = false;
      });
      _showErrorSnackBar('Failed to load interests');
    }
  }

  Future<void> _fetchPopularEvents() async {
    if (_isLoadingMorePopular || !_hasMorePopular) return;

    setState(() {
      _isLoadingMorePopular = true;
      _hasNetworkErrorPopular = false; // Reset error state
    });

    try {
      final response = await apiService.eventService.getUpcomingEvents(
        page: _popularPage,
        interest: _selectedInterest,
      );

      if (response.containsKey('results')) {
        final List<dynamic> results = response['results'];
        final bool hasNextPage = response['next'] != null;
        
        // Debug the response
        print('Popular events response: ${results.length} events, hasNextPage: $hasNextPage');

        if (results.isEmpty && _popularPage == 1) {
          // Don't show a snackbar for empty results, UI will handle this
          setState(() {
            _hasMorePopular = false;
            _isLoadingMorePopular = false;
            _isLoadingPopular = false;
            _isFilteringInProgress = false;
            // Don't set network error flag for empty results
          });
          return;
        }

        setState(() {
          if (_popularPage == 1) {
            _popularEvents = results.map((data) => Event.fromJson(data)).toList();
          } else {
            _popularEvents.addAll(
              results.map((data) => Event.fromJson(data)).toList(),
            );
          }
          _popularPage++;
          _isLoadingPopular = false;
          _isLoadingMorePopular = false;
          _hasMorePopular = hasNextPage;
          _isFilteringInProgress = false;
        });
      } else if (response.containsKey('error')) {
        if (mounted) {
          // Check if this is a true network error or just a server notification
          final isNetworkError = response.containsKey('networkError') ? 
              response['networkError'] : 
              (response['message'] != null && (
                response['message'].toString().contains('network') || 
                response['message'].toString().contains('connection') ||
                response['message'].toString().contains('internet') ||
                response['message'].toString().contains('timeout') ||
                response['message'].toString().contains('host lookup') ||
                response['message'].toString().contains('dns')
              ));
          
          setState(() {
            _hasNetworkErrorPopular = isNetworkError;
            _errorMessagePopular = isNetworkError 
                ? (response['message'] ?? 'Network error: Failed to load popular events')
                : (response['message'] ?? 'No events found');
            _isLoadingPopular = false;
            _isLoadingMorePopular = false;
            _isFilteringInProgress = false;
          });
          
          // Set up auto-retry for network errors
          if (isNetworkError) {
            _setupNetworkErrorAutoRetry();
          }
        }
      } else {
        // Response doesn't contain either results or error - unexpected format
        print('Unexpected response format for popular events: $response');
        setState(() {
          // Do not set network error flag for unexpected format
          _hasMorePopular = false;
          _isLoadingMorePopular = false;
          _isLoadingPopular = false;
          _isFilteringInProgress = false;
        });
      }
    } catch (error) {
      print('Error fetching popular events: $error');
      
      // Check if this is a RangeError, which happens with empty results sometimes
      // This is not a network error - it's an empty result that's being processed incorrectly
      if (error.toString().contains('RangeError') || error.toString().contains('range')) {
        print('Caught RangeError in popular events - treating as empty results');
        setState(() {
          _hasMorePopular = false;
          _isLoadingMorePopular = false;
          _isLoadingPopular = false;
          _isFilteringInProgress = false;
          // Important: Do NOT set network error flag for RangeErrors
        });
        return;
      }
      
      // Check if this is a network error
      final errorString = error.toString().toLowerCase();
      final isNetworkError = errorString.contains('network error') || 
                           errorString.contains('socket') || 
                           errorString.contains('connection') ||
                           errorString.contains('host lookup') ||
                           errorString.contains('dns');
      
      // This is a genuine network error, show error UI
      if (mounted) {
        setState(() {
          _hasNetworkErrorPopular = true;
          _errorMessagePopular = isNetworkError 
              ? 'Network error. Please check your connection and try again.'
              : 'Failed to load events. Please try again later.';
          _isLoadingPopular = false;
          _isLoadingMorePopular = false;
          _isFilteringInProgress = false;
        });
        
        // Set up auto-retry for network errors
        if (isNetworkError) {
          _setupNetworkErrorAutoRetry();
        }
      }
    }
  }

  Future<void> _fetchRecommendedEvents() async {
    if (_isLoadingMoreRecommended || !_hasMoreRecommended) return;

    setState(() {
      _isLoadingMoreRecommended = true;
      _hasNetworkErrorRecommended = false; // Reset error state
    });

    try {
      final response = await apiService.eventService.getRecommendedEvents(
        page: _recommendedPage,
        interest: _selectedInterest,
      );

      if (response.containsKey('results')) {
        final List<dynamic> results = response['results'];
        final bool hasNextPage = response['next'] != null;
        
        // Debug the response
        print('Recommended events response: ${results.length} events, hasNextPage: $hasNextPage');

        if (results.isEmpty && _recommendedPage == 1) {
          // Don't show a snackbar for empty results, UI will handle this
          setState(() {
            _hasMoreRecommended = false;
            _isLoadingMoreRecommended = false;
            _isLoadingRecommended = false;
            _isFilteringInProgress = false;
            // Don't set network error flag for empty results
          });
          return;
        }

        setState(() {
          if (_recommendedPage == 1) {
            _recommendedEvents = results.map((data) => Event.fromJson(data)).toList();
          } else {
            _recommendedEvents.addAll(
              results.map((data) => Event.fromJson(data)).toList(),
            );
          }
          _recommendedPage++;
          _isLoadingRecommended = false;
          _isLoadingMoreRecommended = false;
          _hasMoreRecommended = hasNextPage;
          _isFilteringInProgress = false;
        });
      } else if (response.containsKey('error')) {
        if (mounted) {
          // Check if this is a true network error or just a server notification
          final isNetworkError = response.containsKey('networkError') ? 
              response['networkError'] : 
              (response['message'] != null && (
                response['message'].toString().contains('network') || 
                response['message'].toString().contains('connection') ||
                response['message'].toString().contains('internet') ||
                response['message'].toString().contains('timeout') ||
                response['message'].toString().contains('host lookup') ||
                response['message'].toString().contains('dns')
              ));
          
          setState(() {
            _hasNetworkErrorRecommended = isNetworkError;
            _errorMessageRecommended = isNetworkError 
                ? (response['message'] ?? 'Network error: Failed to load recommended events')
                : (response['message'] ?? 'No events found');
            _isLoadingRecommended = false;
            _isLoadingMoreRecommended = false;
            _isFilteringInProgress = false;
          });
          
          // Set up auto-retry for network errors
          if (isNetworkError) {
            _setupNetworkErrorAutoRetry();
          }
        }
      } else {
        // Response doesn't contain either results or error - unexpected format
        print('Unexpected response format for events: $response');
        setState(() {
          // Do not set network error flag for unexpected format
          _hasMoreRecommended = false;
          _isLoadingMoreRecommended = false;
          _isLoadingRecommended = false;
          _isFilteringInProgress = false;
        });
      }
    } catch (error) {
      print('Error fetching recommended events: $error');
      
      // Check if this is a RangeError, which happens with empty results sometimes
      // This is not a network error - it's an empty result that's being processed incorrectly
      if (error.toString().contains('RangeError') || error.toString().contains('range')) {
        print('Caught RangeError in events - treating as empty results');
        setState(() {
          _hasMoreRecommended = false;
          _isLoadingMoreRecommended = false;
          _isLoadingRecommended = false;
          _isFilteringInProgress = false;
          // Important: Do NOT set network error flag for RangeErrors
        });
        return;
      }
      
      // Check if this is a network error
      final errorString = error.toString().toLowerCase();
      final isNetworkError = errorString.contains('network error') || 
                           errorString.contains('socket') || 
                           errorString.contains('connection') ||
                           errorString.contains('host lookup') ||
                           errorString.contains('dns');
      
      // This is a genuine network error, show error UI
      if (mounted) {
        setState(() {
          _hasNetworkErrorRecommended = true;
          _errorMessageRecommended = isNetworkError 
              ? 'Network error. Please check your connection and try again.'
              : 'Failed to load events. Please try again later.';
          _isLoadingRecommended = false;
          _isLoadingMoreRecommended = false;
          _isFilteringInProgress = false;
        });
        
        // Set up auto-retry for network errors
        if (isNetworkError) {
          _setupNetworkErrorAutoRetry();
        }
      }
    }
  }

  void _showErrorSnackBar(String message) {
    // This method is kept but we're not calling it anymore for network errors
    // Only use it for non-network related errors if needed
  }

  void _onInterestSelected(String interest) {
    setState(() {
      _isFilteringInProgress = true;
      
      if (_selectedInterest == interest) {
        _selectedInterest = null;
      } else {
        _selectedInterest = interest;
      }
      
      // Reset both lists to ensure clean state
      _popularPage = 1;
      _recommendedPage = 1;
      _popularEvents = [];
      _recommendedEvents = [];
      _isLoadingPopular = true;
      _isLoadingRecommended = true;
      _isLoadingMorePopular = false;
      _isLoadingMoreRecommended = false;
      _hasMorePopular = true;
      _hasMoreRecommended = true;
      _hasNetworkErrorPopular = false;
      _hasNetworkErrorRecommended = false;
    });
    
    // Fetch both lists with the new interest
    _fetchPopularEvents();
    _fetchRecommendedEvents();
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
          _popularPage = 1;
          _popularEvents = [];
          _isLoadingPopular = true;
          
          _recommendedPage = 1;
          _recommendedEvents = [];
          _isLoadingRecommended = true;
          
          _hasMorePopular = true;
          _hasMoreRecommended = true;
        }
      });

      // Fetch immediately if filter was cleared
      if (_selectedInterest == null) {
        _fetchPopularEvents();
        _fetchRecommendedEvents();
      }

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
                Icon(Icons.error_outline, color: Theme.of(context).colorScheme.onError, size: 20),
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

  // Setup auto-retry with better tracking
  void _setupNetworkErrorAutoRetry() {
    // Don't schedule multiple retries
    if (_autoRetryScheduled) return;
    
    // Only setup retry if there's actually a network error
    if (!_hasNetworkErrorPopular && !_hasNetworkErrorRecommended) return;
    
    print('Setting up auto-retry for network errors in Events screen');
    _autoRetryScheduled = true;
    
    // Auto retry after 30 seconds
    Future.delayed(const Duration(seconds: 30), () {
      if (!mounted) return;
      
      _autoRetryScheduled = false;
      
      // Only retry if we still have network errors and the screen is mounted
      if ((_hasNetworkErrorPopular || _hasNetworkErrorRecommended) && mounted) {
        print('Auto-retrying events fetch after network error');
        _retryAllSections();
      }
    });
  }
  
  // Create a central retry function for all sections
  void _retryAllSections() {
    setState(() {
      _isLoadingRecommended = true;
      _isLoadingPopular = true;
      _hasNetworkErrorPopular = false;
      _hasNetworkErrorRecommended = false;
      _popularPage = 1;
      _recommendedPage = 1;
      _popularEvents = [];
      _recommendedEvents = [];
    });
    
    // Retry both sections
    _fetchPopularEvents();
    _fetchRecommendedEvents();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);

    // Show network error widget when there's a connection issue
    // Prioritize showing recommended errors since that's the main content
    if (_hasNetworkErrorRecommended || _hasNetworkErrorPopular) {
      return Center(
        child: NetworkErrorWidget(
          onRetry: () {
            // Reset error states
            setState(() {
              _hasNetworkErrorPopular = false;
              _hasNetworkErrorRecommended = false;
              _popularPage = 1;
              _recommendedPage = 1;
              _popularEvents = [];
              _recommendedEvents = [];
              _isLoadingPopular = true;
              _isLoadingRecommended = true;
            });
            
            // Retry all fetches
            _fetchPopularEvents();
            _fetchRecommendedEvents();
          },
          message: "We're having trouble connecting to the network",
          title: 'Connection Error',
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _onRefresh,
      color: theme.colorScheme.primary,
      backgroundColor: theme.colorScheme.surface,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverAppBar(
            floating: true,
            automaticallyImplyLeading: false,
            toolbarHeight: 55,
            backgroundColor: Colors.transparent,
            flexibleSpace: SizedBox(
              height: 55,
              child: _hashtags.isEmpty
                  ? _buildHashtagLoadingIndicator()
                  : SingleChildScrollView(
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
                    ),
            ),
          ),
          
          // Subtitle explaining events are livestreams
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  Icon(
                    Icons.live_tv,
                    size: 18,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    "Discover upcoming live streaming events",
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Popular Events Section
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
                        AppStrings.popularEvents,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        "Live Streams",
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                NotificationListener<ScrollNotification>(
                  onNotification: (scrollInfo) {
                    // For horizontal events list, check if we're within 1.5 cards of the end
                    // Assuming each event card width + padding is around 300
                    if (!_isLoadingMorePopular &&
                        scrollInfo.metrics.maxScrollExtent - scrollInfo.metrics.pixels <= 450) {
                      _fetchPopularEvents();
                    }
                    return true;
                  },
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: SizedBox(
                      height: 300,
                      child: _isLoadingPopular
                          ? ListView.builder(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: 3,
                              itemBuilder: (context, index) => ShimmerEventCard(),
                            )
                          : _popularEvents.isEmpty
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.event_busy,
                                        size: 48,
                                        color: theme.colorScheme.onSurface.withOpacity(0.5),
                                      ),
                                      const SizedBox(height: 16),
                                      RichText(
                                        textAlign: TextAlign.center,
                                        text: TextSpan(
                                          style: theme.textTheme.titleMedium?.copyWith(
                                            color: theme.colorScheme.onSurface.withOpacity(0.7),
                                            fontWeight: FontWeight.w500,
                                          ),
                                          children: [
                                            const TextSpan(text: 'No events found '),
                                            if (_selectedInterest != null) ...[
                                              const TextSpan(text: 'for '),
                                              TextSpan(
                                                text: '#$_selectedInterest',
                                                style: TextStyle(
                                                  color: theme.colorScheme.primary,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Check back later for upcoming live streams',
                                        style: theme.textTheme.bodyMedium?.copyWith(
                                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                )
                              : _buildPopularEvents(),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Recommendations Section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  LocalizedText(
                    AppStrings.recommendedEvents,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  Text(
                    "Live Streams",
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                ],
              ),
            ),
          ),

          // Recommended Events List
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: _isLoadingRecommended
                ? SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => const Padding(
                        padding: EdgeInsets.only(bottom: 16),
                        child: ShimmerFullEventCard(),
                      ),
                      childCount: 3,
                    ),
                  )
                : _recommendedEvents.isEmpty
                    ? SliverToBoxAdapter(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.event_note_outlined,
                                  size: 48,
                                  color: theme.colorScheme.onSurface.withOpacity(0.5),
                                ),
                                const SizedBox(height: 16),
                                RichText(
                                  textAlign: TextAlign.center,
                                  text: TextSpan(
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                                      fontWeight: FontWeight.w500,
                                    ),
                                    children: [
                                      const TextSpan(text: 'No recommended events '),
                                      if (_selectedInterest != null) ...[
                                        const TextSpan(text: 'for '),
                                        TextSpan(
                                          text: '#$_selectedInterest',
                                          style: TextStyle(
                                            color: theme.colorScheme.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Check back later for recommended live streams',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            if (index == _recommendedEvents.length) {
                              return _isLoadingMoreRecommended
                                  ? const Padding(
                                      padding: EdgeInsets.only(bottom: 16),
                                      child: ShimmerFullEventCard(),
                                    )
                                  : const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: FullEventCard(
                                event: _recommendedEvents[index],
                              ),
                            );
                          },
                          childCount: _recommendedEvents.length +
                              (_isLoadingMoreRecommended ? 1 : 0),
                        ),
                      ),
          ),

          // Add bottom padding for better scrolling experience
          const SliverToBoxAdapter(
            child: SizedBox(height: 24),
          ),
        ],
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

  Widget _buildPopularEvents() {
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _popularEvents.length + (_isLoadingMorePopular ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _popularEvents.length) {
          return ShimmerEventCard();
        }
        return EventCard(
          event: _popularEvents[index],
        );
      },
    );
  }

  void _onAddHashtagPressed() {
    // This is a placeholder for future functionality
    print('Add hashtag button pressed in Events screen');
    // You can implement the functionality later
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
}
