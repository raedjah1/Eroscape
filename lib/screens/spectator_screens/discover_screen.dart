import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/hashtag.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/screens/spectator_screens/watch_vision_screen.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:pov/widgets/common/EmptyStateWidget.dart';
import 'package:pov/widgets/creator/CreatorCard.dart';
import 'package:pov/widgets/creator/ShimmerCreatorCard.dart';
import 'package:pov/widgets/hashtag/PlaceholderHashtagButton.dart';
import 'package:pov/widgets/network/NetworkErrorWidget.dart';
import 'package:pov/widgets/visions/VisionCard.dart';
import 'package:pov/widgets/visions/ShimmerVisionCard.dart';
import 'package:provider/provider.dart';
import 'package:pov/widgets/hashtag/HashtagButton.dart';
import '../../models/visions.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';
import 'package:pov/widgets/common/forced_localized_text.dart';
import 'package:pov/utils/app_localizations.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  _DiscoverScreenState createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  List<Creator> _popularCreators = [];
  List<Vision> _trendingVisions = [];
  List<HashTag> _hashtags = [];
  List<HashTag> _popularInterests = [];
  bool _isLoadingCreators = true;
  bool _isLoadingVisions = true;
  bool _isLoadingHashtags = true;
  bool _isLoadingInterests = true;
  bool _isLoadingMoreVisions = false;
  bool _hasMoreVisions = true;
  bool _isLoadingMoreCreators = false;
  bool _hasMoreCreators = true;
  int _currentPage = 1;
  int _creatorsPage = 1;
  String? _selectedInterest;
  late ScrollController _scrollController;
  late ScrollController _creatorsScrollController;
  bool _showHashtags = true;
  late APIIntegrationService apiService;
  bool _hasRefreshedCache = false;
  bool _hasNetworkErrorCreators = false;
  String _errorMessageCreators = '';
  bool _hasNetworkErrorVisions = false;
  String _errorMessageVisions = '';
  bool _hasNetworkErrorInterests = false;
  bool _autoRetryScheduled = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _creatorsScrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    _creatorsScrollController.addListener(_onCreatorsScroll);
    apiService = Provider.of<APIIntegrationService>(context, listen: false);
    _initializeData();
    
    // Add debug code to check translations
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final localizations = AppLocalizations.of(context);
      if (localizations != null) {
        // Check problem keys specifically
        localizations.checkKeys([
          AppStrings.popularHashtags,
          AppStrings.popularCreators,
          AppStrings.trending,
          AppStrings.discover,
          AppStrings.home
        ]);
      }
    });
  }

  void _initializeData() {
    _fetchUserInterests();
    _fetchPopularInterests();
    _fetchPopularCreators();
    _fetchTrendingVisions();
  }

  Future<void> _onRefresh() async {
    setState(() {
      _currentPage = 1;
      _creatorsPage = 1;
      _trendingVisions = [];
      _popularCreators = [];
      _popularInterests = [];
      _isLoadingCreators = true;
      _isLoadingVisions = true;
      _isLoadingInterests = true;
      _hasMoreVisions = true;
      _hasMoreCreators = true;
      _isLoadingMoreCreators = false;
      _hasNetworkErrorCreators = false;
      _hasNetworkErrorVisions = false;
      _hasNetworkErrorInterests = false;
    });
    await Future.wait([
      _fetchUserInterests(),
      _fetchPopularInterests(),
      _fetchPopularCreators(),
      _fetchTrendingVisions(),
    ]);
  }

  void _onScroll() {
    if (_scrollController.position.userScrollDirection ==
        ScrollDirection.forward) {
      setState(() {
        _showHashtags = true;
      });
    } else if (_scrollController.position.userScrollDirection ==
        ScrollDirection.reverse) {
      if (_scrollController.offset > 200) {
        setState(() {
          _showHashtags = false;
        });
      }
    }

    // Check if we're near the end (within 2 vision cards)
    if (!_isLoadingMoreVisions &&
        _hasMoreVisions &&
        _scrollController.position.maxScrollExtent -
                _scrollController.position.pixels <=
            600) {
      _fetchTrendingVisions();
    }
  }

  void _onCreatorsScroll() {
    // Check if we're near the end (within 1.5 creator cards)
    if (!_isLoadingMoreCreators &&
        _hasMoreCreators &&
        _creatorsScrollController.position.maxScrollExtent -
                _creatorsScrollController.position.pixels <=
            450) {
      _fetchPopularCreators();
    }
  }

  Future<void> _fetchUserInterests() async {
    try {
      final interests = await apiService.profileService.getUserInterests();
      if (mounted) {
        setState(() {
          _hashtags = interests;
          _isLoadingHashtags = false;
        });
      }
    } catch (error) {
      print('Error fetching user interests: $error');
      if (mounted) {
        setState(() {
          _isLoadingHashtags = false;
        });
      }
    }
  }

  Future<void> _fetchPopularInterests() async {
    setState(() {
      _hasNetworkErrorInterests = false;
    });
    
    try {
      final interests = await apiService.profileService.getInterests();
      if (mounted) {
        setState(() {
          _popularInterests = interests.length > 9
              ? interests.sublist(0, 9)
              : interests; // Limit to 9 popular interests
          _isLoadingInterests = false;
        });
      }
    } catch (e) {
      print('Error fetching popular interests: $e');
      if (mounted) {
        setState(() {
          _isLoadingInterests = false;
          _hasNetworkErrorInterests = true;
        });
      }
    }
  }

  // Add auto retry for network errors
  void _setupNetworkErrorAutoRetry() {
    // Don't schedule multiple retries
    if (_autoRetryScheduled) return;
    
    // Check if we already have an auto-retry setup
    if (!_hasNetworkErrorCreators && !_hasNetworkErrorVisions && !_hasNetworkErrorInterests) return;
    
    print('Setting up auto-retry for network errors in Discover screen');
    _autoRetryScheduled = true;
    
    // Auto retry after 30 seconds
    Future.delayed(const Duration(seconds: 30), () {
      if (!mounted) return;
      
      _autoRetryScheduled = false;
      
      // Only retry if we still have network errors
      if ((_hasNetworkErrorCreators || _hasNetworkErrorVisions || _hasNetworkErrorInterests) && mounted) {
        print('Auto-retrying discover data after network error');
        _retryAllSections();
      }
    });
  }

  // Update method to catch DNS errors better
  Future<void> _fetchPopularCreators() async {
    if (_isLoadingMoreCreators || !_hasMoreCreators) return;

    setState(() {
      _isLoadingMoreCreators = true;
      _hasNetworkErrorCreators = false; // Reset error state
    });

    try {
      final response = await apiService.profileService.getPopularCreators(
        page: _creatorsPage,
        interest: _selectedInterest,
      );

      // First check if there's a network error reported from service
      if (response.containsKey('error') && response['error'] == true) {
        // Check if this is a network error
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
          _isLoadingCreators = false;
          _isLoadingMoreCreators = false;
          
          if (isNetworkError) {
            _hasNetworkErrorCreators = true;
            _errorMessageCreators = response['message'] ?? 'Network error: Failed to load creators';
            // Setup auto-retry
            _setupNetworkErrorAutoRetry();
          }
        });
        return;
      }

      final List<Creator> creators = List<Creator>.from(response['results']);
      final hasNext = response['hasNext'] as bool;

      if (mounted) {
        setState(() {
          if (_creatorsPage == 1) {
            _popularCreators = creators;
          } else {
            _popularCreators.addAll(creators);
          }
          _creatorsPage++;
          _isLoadingCreators = false;
          _isLoadingMoreCreators = false;
          _hasMoreCreators = hasNext;
        });
      }
    } catch (error) {
      print('Error fetching popular creators: $error');
      
      // Check if this is a network error
      final errorString = error.toString().toLowerCase();
      final isNetworkError = errorString.contains('network error') || 
                           errorString.contains('socket') || 
                           errorString.contains('connection') ||
                           errorString.contains('host lookup') ||
                           errorString.contains('dns');
      
      if (mounted) {
        setState(() {
          _isLoadingCreators = false;
          _isLoadingMoreCreators = false;
          _hasNetworkErrorCreators = true;
          _errorMessageCreators = isNetworkError 
              ? 'Network error. Please check your connection and try again.'
              : 'Failed to load creators. Please try again later.';
        });
        
        // Set up auto-retry for network errors
        if (isNetworkError) {
          _setupNetworkErrorAutoRetry();
        }
      }
    }
  }

  // Update method to catch DNS errors better
  Future<void> _fetchTrendingVisions() async {
    if (_isLoadingMoreVisions || !_hasMoreVisions) return;

    setState(() {
      _isLoadingMoreVisions = true;
      _hasNetworkErrorVisions = false; // Reset error state
    });

    try {
      // Use VisionProvider to get and store visions
      final visionProvider = Provider.of<VisionProvider>(context, listen: false);
      final visions = await visionProvider.getTrendingVisions(
        page: _currentPage,
        interest: _selectedInterest
      );

      if (mounted) {
        setState(() {
          if (_currentPage == 1) {
            _trendingVisions = visions;
          } else {
            // Add new visions, avoid duplicates
            for (var vision in visions) {
              if (!_trendingVisions.any((v) => v.pk == vision.pk)) {
                _trendingVisions.add(vision);
              }
            }
          }
          _currentPage++;
          _isLoadingVisions = false;
          _isLoadingMoreVisions = false;
          _hasMoreVisions = visions.isNotEmpty;
        });
      }
    } catch (error) {
      print('Error fetching trending visions: $error');
      
      // Check if this is a network error
      final errorString = error.toString().toLowerCase();
      final isNetworkError = errorString.contains('network error') || 
                           errorString.contains('socket') || 
                           errorString.contains('connection') ||
                           errorString.contains('host lookup') ||
                           errorString.contains('dns');
      
      if (mounted) {
        setState(() {
          _isLoadingVisions = false;
          _isLoadingMoreVisions = false;
          _hasNetworkErrorVisions = true;
          _errorMessageVisions = isNetworkError 
              ? 'Network error. Please check your connection and try again.'
              : 'Failed to load trending visions. Please try again later.';
        });
        
        // Set up auto-retry for network errors
        if (isNetworkError) {
          _setupNetworkErrorAutoRetry();
        }
      }
    }
  }

  void _onInterestSelected(String interest) {
    setState(() {
      if (_selectedInterest == interest) {
        _selectedInterest = null;
      } else {
        _selectedInterest = interest;
      }
      
      // Reset all data when changing interests
      _creatorsPage = 1;
      _currentPage = 1;
      _popularCreators = [];
      _trendingVisions = [];
      _isLoadingCreators = true;
      _isLoadingVisions = true;
      _isLoadingMoreCreators = false;
      _isLoadingMoreVisions = false;
      _hasMoreCreators = true;
      _hasMoreVisions = true;
      _hasNetworkErrorCreators = false;
      _hasNetworkErrorVisions = false;
    });

    // Fetch both creators and visions with the new interest
    _fetchPopularCreators();
    _fetchTrendingVisions();
  }

  // Add a combined retry function for all sections
  void _retryAllSections() {
    setState(() {
      _currentPage = 1;
      _creatorsPage = 1;
      _trendingVisions = [];
      _popularCreators = [];
      _popularInterests = [];
      _isLoadingCreators = true;
      _isLoadingVisions = true;
      _isLoadingInterests = true;
      _hasMoreVisions = true;
      _hasMoreCreators = true;
      _isLoadingMoreCreators = false;
      _hasNetworkErrorCreators = false;
      _hasNetworkErrorVisions = false;
      _hasNetworkErrorInterests = false;
    });
    
    _fetchUserInterests();
    _fetchPopularInterests();
    _fetchPopularCreators();
    _fetchTrendingVisions();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context);

    // Force clear the cache once when building to ensure fresh translations
    if (!_hasRefreshedCache) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        AppLocalizations.clearCache();
        setState(() {
          _hasRefreshedCache = true;
        });
      });
    }

    // Check if there's a network error in any section
    bool hasNetworkError = _hasNetworkErrorCreators || _hasNetworkErrorVisions || _hasNetworkErrorInterests;

    // Show network error widget when there's a connection issue
    if (hasNetworkError) {
      return Center(
        child: NetworkErrorWidget(
          onRetry: _retryAllSections,
          message: "We're having trouble connecting to the network",
          title: 'Connection Error',
        ),
      );
    }

    return RefreshIndicator(
      color: theme.colorScheme.primary,
      backgroundColor: theme.colorScheme.surface,
      onRefresh: _onRefresh,
      child: CustomScrollView(
        controller: _scrollController,
        slivers: [
          // Popular Hashtags Section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ForcedLocalizedText(
                        AppStrings.popularHashtags,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _isLoadingInterests
                      ? Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ...List.generate(
                              6,
                              (index) => const PlaceholderHashtagButton(),
                            ),
                            // Add plus button even in loading state
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Icon(
                                Icons.add,
                                size: 24,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        )
                      : _popularInterests.isEmpty
                          ? EmptyStateWidget(
                              icon: Icons.tag,
                              message: 'No popular hashtags found',
                              secondaryMessage: 'Check back later for popular hashtags',
                            )
                          : Center(
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  ..._popularInterests.map((hashtag) {
                                    final isSelected =
                                        _selectedInterest == hashtag.name;
                                    return HashtagButton(
                                      hashtag: hashtag.name,
                                      onPressed: () =>
                                          _onInterestSelected(hashtag.name),
                                      color: isSelected
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme.surface,
                                    );
                                  }).toList(),
                                  // Add plus button at the end
                                  GestureDetector(
                                    onTap: _onAddHashtagPressed,
                                    child: Padding(
                                      padding: const EdgeInsets.all(8.0),
                                      child: Icon(
                                        Icons.add,
                                        size: 24,
                                        color: theme.colorScheme.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                ],
              ),
            ),
          ),

          // Popular Creators Section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ForcedLocalizedText(
                        AppStrings.popularCreators,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 240,
                    child: _isLoadingCreators
                        ? _buildCreatorLoadingIndicator()
                        : _popularCreators.isEmpty 
                          ? Center(
                              child: EmptyStateWidget(
                                icon: Icons.person_off,
                                message: 'No popular creators found',
                                hashtag: _selectedInterest,
                                secondaryMessage: _selectedInterest != null
                                    ? 'Try a different hashtag or check back later'
                                    : 'Check back later for popular creators',
                              ),
                            )
                          : _buildPopularCreators(),
                  ),
                ],
              ),
            ),
          ),

          // Trending Visions Section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ForcedLocalizedText(
                        AppStrings.trending,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),

          if (_trendingVisions.isNotEmpty) ...[
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    if (index == _trendingVisions.length) {
                      return _isLoadingMoreVisions
                          ? const ShimmerVisionCard()
                          : const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: VisionCard(
                        vision: _trendingVisions[index],
                        onPressed: () {
                          // Move selected vision to top of list
                          final selectedVision = _trendingVisions[index];
                          setState(() {
                            _trendingVisions.removeAt(index);
                            _trendingVisions.insert(0, selectedVision);
                          });

                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => WatchVisionScreen(
                                visions: _trendingVisions,
                                enableRecommendations: true,
                                isTrending: true,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                  childCount: _trendingVisions.length +
                      (_isLoadingMoreVisions && _hasMoreVisions ? 1 : 0),
                ),
              ),
            ),
          ] else if (_isLoadingVisions) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ShimmerVisionCard(),
              ),
            ),
          ] else ...[
            // Empty state for trending visions
            SliverToBoxAdapter(
              child: SizedBox(
                height: 300,
                child: Center(
                  child: EmptyStateWidget(
                    icon: Icons.videocam_off,
                    message: 'No trending visions found',
                    hashtag: _selectedInterest,
                    secondaryMessage: _selectedInterest != null
                        ? 'Try a different hashtag or check back later'
                        : 'Check back later for trending content',
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHashtagLoadingIndicator() {
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: 5,
      itemBuilder: (context, index) => const Padding(
        padding: EdgeInsets.only(right: 8),
        child: PlaceholderHashtagButton(),
      ),
    );
  }

  Widget _buildCreatorLoadingIndicator() {
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: 5,
      itemBuilder: (context, index) => const Padding(
        padding: EdgeInsets.only(right: 12),
        child: ShimmerCreatorCard(),
      ),
    );
  }

  Widget _buildPopularCreators() {
    return ListView.builder(
      controller: _creatorsScrollController,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _popularCreators.length + (_isLoadingMoreCreators && _hasMoreCreators ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _popularCreators.length) {
          return const Padding(
            padding: EdgeInsets.only(right: 12),
            child: ShimmerCreatorCard(),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(right: 12),
          child: CreatorCard(
            creator: _popularCreators[index],
            onSubscribe: () {
              // Handle subscribe
            },
          ),
        );
      },
    );
  }

  void _onAddHashtagPressed() {
    // This is a placeholder for future functionality
    print('Add hashtag button pressed in Discover screen');
    // You can implement the functionality later
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _creatorsScrollController.dispose();
    super.dispose();
  }
}
