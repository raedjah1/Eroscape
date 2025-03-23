import 'dart:async';
import 'package:async/async.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pov/providers/EventProvider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/models/event.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/widgets/events/EventCard.dart';
import 'package:pov/widgets/events/ShimmerEventCard.dart';
import 'package:pov/widgets/visions/VisionCard.dart';
import 'package:pov/widgets/searching/CreatorSearchCard.dart';
import 'package:pov/widgets/searching/RecentSearchesWidget.dart';
import 'package:pov/widgets/searching/TrendingWidget.dart';
import 'package:pov/widgets/searching/SearchBarWidget.dart';
import 'package:pov/screens/spectator_screens/event_detail_screen.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  _SearchScreenState createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedTab = 'POVs';
  List<Vision> _visions = [];
  List<Event> _events = [];
  List<Creator> _creators = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _page = 1;
  List<String> _recentSearches = [];
  Timer? _debounceTimer;
  CancelableOperation? _currentSearchOperation;
  int _activeRequestId = 0;
  late APIIntegrationService apiService;
  final ScrollController _scrollController = ScrollController();
  
  // Store provider references
  late VisionProvider _visionProvider;
  late EventProvider _eventProvider;
  late ProfileProvider _profileProvider;
  bool _providersInitialized = false;

  // Trending data
  final Map<String, List<String>> _trendingItems = {
    'POVs': ['#Summer2023', '#TravelDiary', '#FoodieLife', '#ArtisticVibes'],
    'Events': [
      'Music Festival 2023',
      'Art Exhibition',
      'Tech Conference',
      'Food Fair'
    ],
    'Creators': ['@topCreator', '@artLover', '@foodieGuru', '@techWhiz']
  };

  // Mock trending data for testing
  final List<Vision> _trendingVisions = [];
  final List<Event> _trendingEvents = [];

  // In the _SearchScreenState class, add these variables
  late KeyboardVisibilityController _keyboardVisibilityController;
  bool _isKeyboardVisible = false;

  @override
  void initState() {
    super.initState();
    apiService = Provider.of<APIIntegrationService>(context, listen: false);
    _loadRecentSearches();
    _scrollController.addListener(_onScroll);
    // Trigger initial search with empty query
    _performSearch('');
    
    // Initialize keyboard visibility controller
    _keyboardVisibilityController = KeyboardVisibilityController();
    _keyboardVisibilityController.onChange.listen((bool visible) {
      if (mounted) {
        setState(() {
          _isKeyboardVisible = visible;
        });
      }
    });
  }
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_providersInitialized) {
      _visionProvider = Provider.of<VisionProvider>(context, listen: false);
      _eventProvider = Provider.of<EventProvider>(context, listen: false);
      _profileProvider = Provider.of<ProfileProvider>(context, listen: false);
      _providersInitialized = true;
    }
  }

  Future<void> _loadRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _recentSearches = prefs.getStringList('recent_searches') ?? [];
    });
  }

  Future<void> _saveSearch(String query) async {
    if (query.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    _recentSearches.insert(0, query);
    _recentSearches = _recentSearches.take(5).toList();
    await prefs.setStringList('recent_searches', _recentSearches);
  }

  void _onScroll() {
    if (_scrollController.position.pixels ==
        _scrollController.position.maxScrollExtent) {
      if (!_isLoading && _hasMore) {
        _page++;
        _performSearch(_searchController.text, loadMore: true);
      }
    }
  }

  Future<void> _performSearch(String query, {bool loadMore = false}) async {
    if (query.isEmpty && !loadMore) {
      setState(() {
        _visions = [];
        _events = [];
        _creators = [];
        _page = 1;
        _hasMore = true;
      });
      return;
    }

    // Cancel any active debounce timer
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();

    // Create a new debounce operation
    _debounceTimer = Timer(const Duration(milliseconds: 500), () async {
      // Cancel previous search operation if exists
      _cancelCurrentSearchOperation();
      
      // Generate a new request ID for tracking
      final requestId = ++_activeRequestId;
      
      print('Starting search [ID: $requestId] for query: "$query", tab: $_selectedTab, loadMore: $loadMore');
      
      if (!loadMore) {
        // Clear existing results immediately to avoid showing stale data
        setState(() {
          _isLoading = true;
          _page = 1;
          
          // Clear the results list for the current tab only
          switch (_selectedTab) {
            case 'POVs':
              _visions = [];
              break;
            case 'Events':
              _events = [];
              break;
            case 'Creators':
              _creators = [];
              break;
          }
        });
      }

      // Create a new cancelable operation
      _currentSearchOperation = CancelableOperation.fromFuture(
        _executeSearch(query, loadMore, requestId),
        onCancel: () {
          print('Search operation [ID: $requestId] was cancelled');
          // No need to update UI state on cancel as we'll show loading state for the next request
        },
      );

      try {
        // Wait for the operation to complete
        await _currentSearchOperation?.valueOrCancellation();
        
        if (requestId != _activeRequestId) {
          print('Search [ID: $requestId] completed but is no longer the active request');
          return; // Don't process results from outdated requests
        }
        
        if (!loadMore) {
          await _saveSearch(query);
        }
      } catch (e) {
        // Only show error if this is still the active request and not cancelled
        if (mounted && requestId == _activeRequestId && !_isCancellationError(e.toString())) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.error_outline, color: Colors.white),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Error performing search: $e')),
                  TextButton(
                    onPressed: () => _performSearch(query),
                    child: const Text('RETRY',
                        style: TextStyle(color: Colors.white)),
                  )
                ],
              ),
              backgroundColor: Theme.of(context).colorScheme.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } finally {
        if (mounted && requestId == _activeRequestId) {
          setState(() => _isLoading = false);
        }
      }
    });
  }
  
  // Helper method to execute the actual search based on selected tab
  Future<void> _executeSearch(String query, bool loadMore, int requestId) async {
    switch (_selectedTab) {
      case 'POVs':
        // Cancel any ongoing search requests at the network level
        _visionProvider.cancelSearchRequests();
        
        final results = await _visionProvider.searchVisions(
          query, 
          page: loadMore ? _page : 1,
          clearExisting: !loadMore
        );
        
        // Only process if this is still the current request
        if (requestId == _activeRequestId && mounted) {
          setState(() {
            if (!loadMore) {
              // For a new search, completely replace the current results
              _visions = List.from(results);
            } else {
              // For pagination, ensure we don't add duplicates
              final Set<int> existingIds = _visions.map((v) => v.pk).toSet();
              final newUniqueVisions = results.where((v) => !existingIds.contains(v.pk)).toList();
              
              print('UI: Adding ${newUniqueVisions.length} unique visions (filtered out ${results.length - newUniqueVisions.length} duplicates)');
              _visions.addAll(newUniqueVisions);
            }
            _hasMore = _visionProvider.searchHasMorePages;
          });
        }
        break;

      case 'Events':
        final results = await _eventProvider.searchEvents(query);
        
        // Only process if this is still the current request
        if (requestId == _activeRequestId && mounted) {
          setState(() {
            if (!loadMore) {
              _events = List.from(results);
            } else {
              // For pagination, ensure we don't add duplicates - use the appropriate ID field
              final Set<dynamic> existingIds = _events.map((e) => e.pk).toSet();
              final newUniqueEvents = results.where((e) => !existingIds.contains(e.pk)).toList();
              _events.addAll(newUniqueEvents);
            }
            _hasMore = results.isNotEmpty;
          });
        }
        break;

      case 'Creators':
        final results = await _profileProvider.searchCreators(query);
        
        // Only process if this is still the current request
        if (requestId == _activeRequestId && mounted) {
          setState(() {
            if (!loadMore) {
              _creators = List.from(results);
            } else {
              // For pagination, ensure we don't add duplicates - use the appropriate ID field
              final Set<dynamic> existingIds = _creators.map((c) => c.pk).toSet();
              final newUniqueCreators = results.where((c) => !existingIds.contains(c.pk)).toList();
              _creators.addAll(newUniqueCreators);
            }
            _hasMore = results.isNotEmpty;
          });
        }
        break;
    }
  }
  
  // Helper method to cancel current search operation
  void _cancelCurrentSearchOperation() {
    if (_currentSearchOperation != null) {
      print('Cancelling previous search operation');
      _currentSearchOperation!.cancel();
      _currentSearchOperation = null;
    }
  }
  
  // Helper method to check if an error is a cancellation error
  bool _isCancellationError(String errorMessage) {
    return errorMessage.toLowerCase().contains('cancel');
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        // Dismiss keyboard when tapping outside of text fields
        if (_isKeyboardVisible) {
          FocusScope.of(context).unfocus();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              SearchBarWidget(
                controller: _searchController,
                onChanged: _performSearch,
                onBackPressed: () => Navigator.pop(context),
                hintText: 'Type to Search',
                // Added autofocus
              ),

              // Tab Buttons
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: ['POVs', 'Events', 'Creators'].map((tab) {
                    final isSelected = _selectedTab == tab;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Container(
                          height: 40,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    Theme.of(context).colorScheme.onSurface.withOpacity(0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () {
                                setState(() {
                                  // If changing tabs, clear the current results first
                                  if (_selectedTab != tab) {
                                    _visions = [];
                                    _events = [];
                                    _creators = [];
                                    _page = 1;
                                  }
                                  
                                  _selectedTab = tab;
                                  if (_searchController.text.isNotEmpty) {
                                    _performSearch(_searchController.text);
                                  }
                                });
                              },
                              child: Center(
                                child: Text(
                                  tab,
                                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                    color: isSelected
                                        ? Theme.of(context).colorScheme.onPrimary
                                        : Theme.of(context).colorScheme.onSurface,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              // Results
              Expanded(
                child: _buildResults(),
              ),
            ],
          ),
        ),
        resizeToAvoidBottomInset: true,
      ),
    );
  }

  Widget _buildResults() {
    if (_searchController.text.isEmpty) {
      return ListView(
        children: [
          if (_recentSearches.isNotEmpty)
            RecentSearchesWidget(
              recentSearches: _recentSearches.toSet(),
              onSearchSelected: (search) {
                _searchController.text = search;
                _performSearch(search);
              },
              onClearAll: () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.remove('recent_searches');
                setState(() => _recentSearches = []);
              },
            ),
        ],
      );
    }

    Widget buildEmptyState() {
      final theme = Theme.of(context);
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 64,
              color: theme.colorScheme.onSurface.withOpacity(0.4),
            ),
            const SizedBox(height: 16),
            Text(
              'No Results Found',
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.8),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try different keywords or check spelling',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
          ],
        ),
      );
    }
    
    // De-duplicate lists to ensure we never show duplicates, even if they got into the lists
    void deduplicateLists() {
      if (_visions.isNotEmpty) {
        final uniqueVisions = <Vision>[];
        final seenIds = <int>{};
        
        for (final vision in _visions) {
          if (!seenIds.contains(vision.pk)) {
            uniqueVisions.add(vision);
            seenIds.add(vision.pk);
          }
        }
        
        if (uniqueVisions.length != _visions.length) {
          print('Filtered out ${_visions.length - uniqueVisions.length} duplicate visions in the UI render phase');
          _visions = uniqueVisions;
        }
      }
      
      if (_events.isNotEmpty) {
        final uniqueEvents = <Event>[];
        final seenIds = <dynamic>{};
        
        for (final event in _events) {
          if (!seenIds.contains(event.pk)) {
            uniqueEvents.add(event);
            seenIds.add(event.pk);
          }
        }
        
        if (uniqueEvents.length != _events.length) {
          print('Filtered out ${_events.length - uniqueEvents.length} duplicate events in the UI render phase');
          _events = uniqueEvents;
        }
      }
      
      if (_creators.isNotEmpty) {
        final uniqueCreators = <Creator>[];
        final seenIds = <dynamic>{};
        
        for (final creator in _creators) {
          if (!seenIds.contains(creator.pk)) {
            uniqueCreators.add(creator);
            seenIds.add(creator.pk);
          }
        }
        
        if (uniqueCreators.length != _creators.length) {
          print('Filtered out ${_creators.length - uniqueCreators.length} duplicate creators in the UI render phase');
          _creators = uniqueCreators;
        }
      }
    }
    
    // Deduplicate before showing the results
    deduplicateLists();

    switch (_selectedTab) {
      case 'POVs':
        // Always show shimmer loading when loading is true
        if (_isLoading && _visions.isEmpty) {
          print('Showing shimmer loading for POVs search');
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: 3,
            itemBuilder: (context, index) => const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: ShimmerEventCard(),
            ),
          );
        }
        
        // Show empty state only when not loading and no results
        if (!_isLoading && _visions.isEmpty) {
          return buildEmptyState();
        }
        
        return ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.all(16),
          itemCount: _visions.length + (_isLoading && _hasMore ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == _visions.length) {
              return const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: ShimmerEventCard(),
              );
            }
            return VisionCard(
              vision: _visions[index],
              onPressed: () {
                // TODO: Implement vision detail navigation when screen is available
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Vision detail coming soon'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            );
          },
        );

      case 'Events':
        // Always show shimmer loading when loading is true
        if (_isLoading && _events.isEmpty) {
          print('Showing shimmer loading for Events search');
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: 3,
            itemBuilder: (context, index) => const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: ShimmerEventCard(),
            ),
          );
        }
        
        // Show empty state only when not loading and no results
        if (!_isLoading && _events.isEmpty) {
          return buildEmptyState();
        }
        
        return ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.all(16),
          itemCount: _events.length + (_isLoading && _hasMore ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == _events.length) {
              return const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: ShimmerEventCard(),
              );
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: EventCard(
                event: _events[index],
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => EventDetailScreen(
                        event: _events[index],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        );

      case 'Creators':
        // Always show shimmer loading when loading is true
        if (_isLoading && _creators.isEmpty) {
          print('Showing shimmer loading for Creators search');
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: 3,
            itemBuilder: (context, index) => const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: ShimmerEventCard(),
            ),
          );
        }
        
        // Show empty state only when not loading and no results
        if (!_isLoading && _creators.isEmpty) {
          return buildEmptyState();
        }
        
        return ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.all(16),
          itemCount: _creators.length + (_isLoading && _hasMore ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == _creators.length) {
              return const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: ShimmerEventCard(),
              );
            }
            return CreatorSearchCard(
              creator: _creators[index],
              onTap: () {
                // TODO: Implement creator profile navigation when screen is available
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Creator profile coming soon'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            );
          },
        );

      default:
        return const SizedBox.shrink();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounceTimer?.cancel();
    _cancelCurrentSearchOperation();
    _scrollController.dispose();
    
    // Cancel any ongoing network requests when component is disposed
    if (_selectedTab == 'POVs' && _providersInitialized) {
      _visionProvider.cancelSearchRequests();
    }
    
    super.dispose();
  }
}
