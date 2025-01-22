import 'dart:async';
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
import 'package:pov/screens/spectator_screens/event_detail_screen.dart';
import 'package:pov/services/api/api_integration_service.dart';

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
  late APIIntegrationService apiService;
  final ScrollController _scrollController = ScrollController();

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

  @override
  void initState() {
    super.initState();
    apiService = Provider.of<APIIntegrationService>(context, listen: false);
    _loadRecentSearches();
    _scrollController.addListener(_onScroll);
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
      });
      return;
    }

    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();

    _debounceTimer = Timer(const Duration(milliseconds: 500), () async {
      if (!loadMore) {
        setState(() {
          _isLoading = true;
          _page = 1;
        });
      }

      try {
        switch (_selectedTab) {
          case 'POVs':
            final visionProvider =
                Provider.of<VisionProvider>(context, listen: false);
            final results = await visionProvider.searchVisions(query);
            if (!loadMore) {
              _visions = results;
            } else {
              _visions.addAll(results);
            }
            _hasMore = results.isNotEmpty;
            break;

          case 'Events':
            final eventProvider =
                Provider.of<EventProvider>(context, listen: false);
            final results = await eventProvider.searchEvents(query);
            if (!loadMore) {
              _events = results;
            } else {
              _events.addAll(results);
            }
            _hasMore = results.isNotEmpty;
            break;

          case 'Creators':
            final profileProvider =
                Provider.of<ProfileProvider>(context, listen: false);
            final results = await profileProvider.searchCreators(query);
            if (!loadMore) {
              _creators = results;
            } else {
              _creators.addAll(results);
            }
            _hasMore = results.isNotEmpty;
            break;
        }

        if (!loadMore) {
          await _saveSearch(query);
        }
      } catch (e) {
        if (mounted) {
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
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    });
  }

  Future<void> _handleReminder(Event event) async {
    try {
      final response =
          await apiService.eventService.addOrRemoveFromRemindMe(event.pk);
      if (response['error'] != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  event.isInRemindMeList
                      ? Icons.notifications_off
                      : Icons.notifications_active,
                  color: Colors.white,
                ),
                const SizedBox(width: 8),
                Text(event.isInRemindMeList
                    ? 'Reminder removed'
                    : 'Reminder set'),
              ],
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.error_outline, color: Colors.white),
              SizedBox(width: 8),
              Text('Failed to update reminder'),
            ],
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Search Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color:
                                theme.colorScheme.onSurface.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: _performSearch,
                        decoration: InputDecoration(
                          hintText: 'Type to Search',
                          border: InputBorder.none,
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 16),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _searchController.clear();
                                    _performSearch('');
                                  },
                                )
                              : Icon(Icons.search,
                                  color: theme.colorScheme.onSurface),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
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
                              ? theme.colorScheme.primary
                              : theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  theme.colorScheme.onSurface.withOpacity(0.05),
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
                                _selectedTab = tab;
                                if (_searchController.text.isNotEmpty) {
                                  _performSearch(_searchController.text);
                                }
                              });
                            },
                            child: Center(
                              child: Text(
                                tab,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: isSelected
                                      ? theme.colorScheme.onPrimary
                                      : theme.colorScheme.onSurface,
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
              child: _isLoading && _page == 1
                  ? ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: 3,
                      itemBuilder: (context, index) => const Padding(
                        padding: EdgeInsets.only(bottom: 16),
                        child: ShimmerEventCard(),
                      ),
                    )
                  : _buildResults(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResults() {
    if (_searchController.text.isEmpty) {
      return ListView(
        children: [
          TrendingWidget(
            selectedTab: _selectedTab,
            trendingItems: _trendingItems[_selectedTab] ?? [],
            trendingVisions: _selectedTab == 'POVs' ? _trendingVisions : null,
            trendingEvents: _selectedTab == 'Events' ? _trendingEvents : null,
            onItemSelected: (item) {
              _searchController.text = item;
              _performSearch(item);
            },
            isLoading: _isLoading,
            onEventSelected: (event) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => EventDetailScreen(event: event),
                ),
              );
            },
            onVisionSelected: (vision) {
              // TODO: Implement vision detail navigation
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Vision detail coming soon'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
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

    switch (_selectedTab) {
      case 'POVs':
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
                onToggleReminder: () => _handleReminder(_events[index]),
              ),
            );
          },
        );

      case 'Creators':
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
    _scrollController.dispose();
    super.dispose();
  }
}
