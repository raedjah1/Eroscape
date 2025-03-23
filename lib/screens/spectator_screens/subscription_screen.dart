import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pov/models/hashtag.dart';
import 'package:pov/providers/SubscriptionProvider.dart';
import 'package:pov/screens/creator_screens/creator_profile_screen.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:logging/logging.dart';
import 'dart:math';
import '../../models/creator.dart';
import '../../models/visions.dart';
import '../../services/api/api_integration_service.dart';
import '../../widgets/subscriptions/MiniSubscribtionCard.dart';
import '../../widgets/visions/VisionCard.dart';
import '../../widgets/visions/ShimmerVisionCard.dart';
import '../../widgets/hashtag/HomeHashtagButton.dart';
import '../../widgets/hashtag/PlaceholderHashtagButton.dart';
import '../../widgets/creator/CreatorCard.dart';
import '../../widgets/creator/ShimmerCreatorCard.dart';
import '../../widgets/subscriptions/ShimmerMiniSubscriptionCard.dart';
import '../../widgets/network/NetworkErrorWidget.dart';
import '../spectator_screens/watch_vision_screen.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';

// Initialize logger
void _initializeLogger() {
  Logger.root.level = Level.ALL;
  Logger.root.onRecord.listen((record) {
    print('${record.level.name}: ${record.time}: ${record.message}');
  });
}

class SubscriptionsScreen extends StatefulWidget {
  const SubscriptionsScreen({super.key});

  @override
  _SubscriptionsScreenState createState() => _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends State<SubscriptionsScreen> {
  final _logger = Logger('SubscriptionsScreen');

  List<Creator> _subscribedCreators = [];
  List<Creator> _popularCreators = [];
  Map<int, List<Vision>> _creatorVisions = {};
  Map<int, bool> _loadingCreatorVisions = {};
  Map<int, bool> _hasLoadedVisions = {};
  bool _isLoading = true;
  bool _isLoadingMore = false;
  int _currentPage = 1;
  final int _perPage = 10;
  List<HashTag> _hashtags = [];
  bool _isLoadingHashtags = true;
  String? _selectedInterest;
  int? _selectedCreatorId;
  late ScrollController _scrollController;
  
  // Add network error tracking variables
  bool _hasNetworkError = false;
  String _errorMessage = '';
  
  // Add auto-retry tracking
  bool _autoRetryScheduled = false;
  
  // Add a variable to track the last time we checked for subscription changes
  DateTime? _lastCheckedSubscriptionTime;

  @override
  void initState() {
    super.initState();
    _initializeLogger(); // Initialize logger
    _logger.info('Initializing SubscriptionsScreen');
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    // Start loading data in the next frame to avoid any potential build issues
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    
    // Check if the subscription provider has changed since our last check
    final subscriptionProvider = Provider.of<SubscriptionProvider>(context, listen: false);
    final currentChangeTime = subscriptionProvider.lastSubscriptionChangeTime;
    
    _logger.info('didChangeDependencies called, checking subscription changes');
    _logger.info('Last checked: $_lastCheckedSubscriptionTime, Current change time: $currentChangeTime');
    
    // If this is our first check or the subscription data has changed since our last check
    if (_lastCheckedSubscriptionTime == null || 
        _lastCheckedSubscriptionTime!.isBefore(currentChangeTime)) {
      _logger.info('Subscription changes detected, refreshing data');
      
      // Refresh the subscriptions data
      _onRefresh();
      
      // Update our last checked time
      _lastCheckedSubscriptionTime = currentChangeTime;
    }
  }

  Future<void> _loadInitialData() async {
    _logger.info('Loading initial data');
    setState(() {
      _isLoading = true;
      _hasNetworkError = false;
    });

    try {
      await _fetchSubscribedCreators();
      await _fetchUserInterests();
      _logger.info('Initial data loaded successfully');
      
      // Update the last checked time after loading initial data
      final subscriptionProvider = Provider.of<SubscriptionProvider>(context, listen: false);
      _lastCheckedSubscriptionTime = subscriptionProvider.lastSubscriptionChangeTime;
      _logger.info('Set initial last checked subscription time: $_lastCheckedSubscriptionTime');
    } catch (e) {
      _logger.severe('Error loading initial data: $e');
      
      // Check if this is a network error
      final errorString = e.toString().toLowerCase();
      final isNetworkError = errorString.contains('network error') || 
                             errorString.contains('socket') || 
                             errorString.contains('connection') ||
                             errorString.contains('host lookup') ||
                             errorString.contains('dns');
      
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasNetworkError = true;
          _errorMessage = "We're having trouble connecting to the network";
        });
        
        // Set up auto-retry for network errors
        if (isNetworkError) {
          _setupNetworkErrorAutoRetry();
        }
      }
    }
  }

  // Setup auto-retry with better tracking
  void _setupNetworkErrorAutoRetry() {
    // Don't schedule multiple retries
    if (_autoRetryScheduled) return;
    
    // Only setup retry if there's actually a network error
    if (!_hasNetworkError) return;
    
    _logger.info('Setting up auto-retry for network errors in Subscriptions screen');
    _autoRetryScheduled = true;
    
    // Auto retry after 30 seconds
    Future.delayed(const Duration(seconds: 30), () {
      if (!mounted) return;
      
      _autoRetryScheduled = false;
      
      // Only retry if we still have network errors and the screen is mounted
      if (_hasNetworkError && mounted) {
        _logger.info('Auto-retrying data load after network error');
        _loadInitialData();
      }
    });
  }

  void _onScroll() {
    if (_scrollController.position.pixels ==
        _scrollController.position.maxScrollExtent) {
      _fetchMorePopularCreators();
    }
  }

  Future<void> _onRefresh() async {
    _logger.info('Refreshing data');
    setState(() {
      _isLoading = true;
      _currentPage = 1;
      _subscribedCreators = [];
      _popularCreators = [];
      _creatorVisions = {};
      _loadingCreatorVisions = {};
      _hasLoadedVisions = {};
      _hashtags = [];
      _isLoadingHashtags = true;
      _selectedInterest = null;
      _selectedCreatorId = null;
      _hasNetworkError = false;
      _autoRetryScheduled = false;
    });

    await _loadInitialData();
    
    // Update the last checked time after refreshing
    final subscriptionProvider = Provider.of<SubscriptionProvider>(context, listen: false);
    _lastCheckedSubscriptionTime = subscriptionProvider.lastSubscriptionChangeTime;
    _logger.info('Updated last checked subscription time: $_lastCheckedSubscriptionTime');
  }

  Future<void> _fetchPopularCreators() async {
    final apiService =
        Provider.of<APIIntegrationService>(context, listen: false);
    try {
      final response = await apiService.profileService.getPopularCreators();
      
      // First check if there's a network error in the response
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
        
        if (mounted) {
          setState(() {
            _hasNetworkError = isNetworkError;
            _errorMessage = isNetworkError 
                ? "We're having trouble connecting to the network"
                : 'Failed to load creators. Please try again later.';
          });
          
          // Set up auto-retry for network errors
          if (isNetworkError) {
            _setupNetworkErrorAutoRetry();
          }
        }
        return;
      }
      
      final creators = response['results'] as List<Creator>;
      if (mounted) {
        setState(() {
          _popularCreators = creators;
        });
      }
    } catch (e) {
      _logger.warning('Error fetching popular creators: $e');
      
      // Check if this is a network error
      final errorString = e.toString().toLowerCase();
      final isNetworkError = errorString.contains('network error') || 
                             errorString.contains('socket') || 
                             errorString.contains('connection') ||
                             errorString.contains('host lookup') ||
                             errorString.contains('dns');
      
      if (mounted) {
        setState(() {
          _hasNetworkError = true;
          _errorMessage = "We're having trouble connecting to the network";
        });
        
        // Set up auto-retry for network errors
        if (isNetworkError) {
          _setupNetworkErrorAutoRetry();
        }
      }
    }
  }

  Future<void> _fetchUserInterests() async {
    final apiService =
        Provider.of<APIIntegrationService>(context, listen: false);
    try {
      final interests = await apiService.profileService.getUserInterests();
      if (mounted) {
        setState(() {
          _hashtags = interests;
          _isLoadingHashtags = false;
        });
      }
    } catch (e) {
      _logger.warning('Error fetching user interests: $e');
      if (mounted) {
        setState(() {
          _isLoadingHashtags = false;
        });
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
    });
    _fetchPopularCreators();
  }

  void _onCreatorSelected(int creatorId) {
    _logger.info('Creator selected: $creatorId, current selected: $_selectedCreatorId');
    
    // If the creator is already selected, do nothing
    if (_selectedCreatorId == creatorId) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CreatorProfileScreen(
            creator: _subscribedCreators.firstWhere((creator) => creator.pk == creatorId),
          ),
        ),
      );

      return;
    }
    
    _logger.info('Setting selected creator to: $creatorId');
    
    // Set the selected creator ID first
    setState(() {
      _selectedCreatorId = creatorId;
    });
    
    // Check if we need to fetch visions
    bool needsFetch = !(_hasLoadedVisions[creatorId] ?? false);
    _logger.info('Need to fetch visions for creator $creatorId: $needsFetch');
    
    if (needsFetch) {
      // Fetch visions for this creator
      _fetchVisionsByCreator(creatorId);
    } else {
      _logger.info('Using cached visions for creator $creatorId');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    // Listen to the SubscriptionProvider for changes
    Provider.of<SubscriptionProvider>(context);
    
    // Log the current state for debugging
    _logger.info('Building UI with state: isLoading=$_isLoading, selectedCreatorId=$_selectedCreatorId');
    if (_selectedCreatorId != null) {
      _logger.info('Selected creator state: loading=${_loadingCreatorVisions[_selectedCreatorId]}, hasLoaded=${_hasLoadedVisions[_selectedCreatorId]}, visionsCount=${_creatorVisions[_selectedCreatorId]?.length ?? 0}');
    }

    // Show network error widget center stage when there's a connection issue
    if (_hasNetworkError) {
      return Center(
        child: NetworkErrorWidget(
          onRetry: _onRefresh,
          message: _errorMessage,
          title: 'Connection Error',
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: _subscribedCreators.isEmpty ? 16 : 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  LocalizedText(
                    _subscribedCreators.isEmpty ? AppStrings.trendingCreators : AppStrings.subscribedCreators,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isLoading) ...[
            SliverToBoxAdapter(
              child: SizedBox(
                height: 120,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: 6,
                  itemBuilder: (context, index) => const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.0),
                    child: ShimmerMiniSubscriptionCard(),
                  ),
                ),
              ),
            ),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ShimmerVisionCard(),
                ),
                childCount: 3,
              ),
            ),
          ] else if (_subscribedCreators.isEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: theme.colorScheme.onSurface.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.explore_outlined,
                        size: 48,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: 16),
                      LocalizedText(
                        AppStrings.discoverCreators,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      LocalizedText(
                        AppStrings.notSubscribedYet,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(child: _buildHashtagBar()),
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.6,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    if (index >= _popularCreators.length) {
                      return const ShimmerCreatorCard();
                    }
                    return CreatorCard(
                        creator: _popularCreators[index],
                        onSubscribe: () {
                          // Handle subscribe action
                          _logger.info('Subscribed to: ${_popularCreators[index].username}');
                          // Refresh the data after subscribing
                          _onRefresh();
                        });
                  },
                  childCount:
                      _popularCreators.length + (_isLoadingMore ? 2 : 0),
                ),
              ),
            )
          ] else ...[
            SliverToBoxAdapter(child: _buildSubscribedCreators()),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final creator = _subscribedCreators[index];
                  final visions = _creatorVisions[creator.pk] ?? [];
                  final isLoading = _loadingCreatorVisions[creator.pk] ?? false;
                  final hasLoaded = _hasLoadedVisions[creator.pk] ?? false;

                  if (_selectedCreatorId != null &&
                      _selectedCreatorId != creator.pk) {
                    return const SizedBox.shrink();
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 16.0, top: 16.0),
                        child: GestureDetector(
                          onTap: () => _onCreatorSelected(creator.pk),
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _selectedCreatorId == creator.pk
                                    ? Theme.of(context).colorScheme.primary
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: (_selectedCreatorId == creator.pk)
                              ? CircleAvatar(
                                  backgroundImage: creator.profilePicUrl != null &&
                                          creator.profilePicUrl!.isNotEmpty
                                      ? CachedNetworkImageProvider(
                                          creator.profilePicUrl!)
                                      : const AssetImage(
                                              'assets/images/default_profile.png')
                                          as ImageProvider,
                                  radius: 16,
                                )
                              : ColorFiltered(
                                  colorFilter: const ColorFilter.matrix([
                                    0.5, 0.5, 0.5, 0, 0, // red
                                    0.5, 0.5, 0.5, 0, 0, // green
                                    0.5, 0.5, 0.5, 0, 0, // blue
                                    0, 0, 0, 1, 0, // alpha
                                  ]),
                                  child: CircleAvatar(
                                    backgroundImage: creator.profilePicUrl != null &&
                                            creator.profilePicUrl!.isNotEmpty
                                        ? CachedNetworkImageProvider(
                                            creator.profilePicUrl!)
                                        : const AssetImage(
                                                'assets/images/default_profile.png')
                                            as ImageProvider,
                                    radius: 16,
                                  ),
                                ),
                          ),
                        ),
                      ),
                      if (isLoading) ...[
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: ShimmerVisionCard(),
                        ),
                      ] else if (hasLoaded && visions.isEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 16, horizontal: 24),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.surface,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withOpacity(0.05),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.videocam_off_rounded,
                                    size: 48,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withOpacity(0.7),
                                  ),
                                  const SizedBox(height: 12),
                                  LocalizedText(
                                    AppStrings.noVisionsAvailable,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                        ),
                                  ),
                                  const SizedBox(height: 8),
                                  LocalizedText(
                                    AppStrings.creatorHasntPosted,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface
                                              .withOpacity(0.7),
                                          fontWeight: FontWeight.w500,
                                        ),
                                  ),
                                  const SizedBox(height: 16),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary
                                          .withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      'Check back later',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelMedium
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary,
                                            fontWeight: FontWeight.w500,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ] else ...[
                        ...visions
                            .map((vision) => Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 8),
                                  child: VisionCard(
                                    vision: vision,
                                    onPressed: () {
                                      // Move selected vision to top of list
                                      final selectedVision = vision;
                                      final visionsList =
                                          _creatorVisions[creator.pk] ?? [];
                                      visionsList.remove(vision);
                                      visionsList.insert(0, selectedVision);

                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              WatchVisionScreen(
                                            visions: visionsList,
                                            enableRecommendations: true,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ))
                            .toList(),
                      ],
                    ],
                  );
                },
                childCount: _subscribedCreators.length,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildShimmerGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.6,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: 6,
      itemBuilder: (context, index) => const ShimmerCreatorCard(),
    );
  }

  Widget _buildSubscribedCreatorsShimmer() {
    return SizedBox(
      height: 120,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 5,
        itemBuilder: (context, index) {
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.0),
            child: ShimmerMiniSubscriptionCard(),
          );
        },
      ),
    );
  }

  Widget _buildSubscribedCreators() {
    return SizedBox(
      height: 120,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _subscribedCreators.length + (_isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _subscribedCreators.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.0),
              child: ShimmerMiniSubscriptionCard(),
            );
          }
          final creator = _subscribedCreators[index];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: MiniSubscriptionCard(
              creator: creator,
              isSelected: _selectedCreatorId == creator.pk,
              onUnsubscribe: () {
                _logger.info('Unsubscribed from: ${creator.username}');
                // Refresh the data after unsubscribing
                _onRefresh();
              },
              onTap: _onCreatorSelected,
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Text(
        title,
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
      ),
    );
  }

  Widget _buildHashtagBar() {
    if (_isLoadingHashtags) {
      return _buildHashtagLoadingIndicator();
    }
    return _buildHashtagList();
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
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: HomeHashtagButton(
                hashtag: hashtag.name,
                isSelected: _selectedInterest == hashtag.name,
                onPressed: () => _onInterestSelected(hashtag.name),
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

  void _onAddHashtagPressed() {
    // This is a placeholder for future functionality
    print('Add hashtag button pressed in Subscriptions screen');
    // You can implement the functionality later
  }

  Future<void> _fetchMorePopularCreators() async {
    if (_isLoadingMore) return;

    setState(() {
      _isLoadingMore = true;
    });

    try {
      final apiService =
          Provider.of<APIIntegrationService>(context, listen: false);
      final response = await apiService.profileService
          .getPopularCreators(page: _currentPage + 1);
      final creators = response['results'] as List<Creator>;
      final hasNext = response['hasNext'] as bool;

      if (mounted) {
        setState(() {
          _popularCreators.addAll(creators);
          _isLoadingMore = false;
          if (hasNext) {
            _currentPage++;
          }
        });
      }
    } catch (e) {
      _logger.warning('Error fetching more popular creators: $e');
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
        });
      }
    }
  }

  Future<void> _fetchSubscribedCreators({int page = 1}) async {
    final apiService =
        Provider.of<APIIntegrationService>(context, listen: false);
    try {
      _logger.info('Fetching subscribed creators, page: $page');
      final creators = await apiService.subscriptionsService
          .getSubscribedCreators(page: page, perPage: _perPage);
      _logger.info('Fetched ${creators.length} subscribed creators');

      if (mounted) {
        setState(() {
          if (page == 1) {
            _subscribedCreators = creators;
          } else {
            _subscribedCreators.addAll(creators);
          }
          
          // Set loading to false immediately
          _isLoading = false;
          _isLoadingMore = false;
        });

        if (_subscribedCreators.isEmpty) {
          _logger.info('No subscribed creators found, fetching popular creators');
          await _fetchPopularCreators();
        } else {
          // Select the first creator by default
          if (page == 1 && _selectedCreatorId == null && _subscribedCreators.isNotEmpty) {
            _logger.info('Selecting first creator by default: ${_subscribedCreators[0].pk}');
            // Get the first creator's ID
            final firstCreatorId = _subscribedCreators[0].pk;
            
            // Set as selected - do this in a separate setState to avoid race conditions
            setState(() {
              _selectedCreatorId = firstCreatorId;
              // Initialize maps for the first creator
              _loadingCreatorVisions[firstCreatorId] = true;
              _hasLoadedVisions[firstCreatorId] = false;
            });
            
            // Load their visions - call this OUTSIDE of setState
            _fetchVisionsByCreator(firstCreatorId);
          }
        }
      }
    } catch (e) {
      _logger.warning('Error fetching subscribed creators: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
        });
        
        // Comment out non-critical error message
        // ScaffoldMessenger.of(context).showSnackBar(
        //   SnackBar(content: Text('Failed to load subscribed creators: ${e.toString()}')),
        // );
      }
    }
  }

  Future<void> _fetchVisionsByCreator(int creatorId) async {
    _logger.info('Fetching visions for creator: $creatorId');
    
    // IMPORTANT: Set loading state first in a separate setState call
    // to ensure UI updates properly
    setState(() {
      _loadingCreatorVisions[creatorId] = true;
      _hasLoadedVisions[creatorId] = false;
    });

    try {
      final apiService = Provider.of<APIIntegrationService>(context, listen: false);
      _logger.info('Calling API for creator visions: $creatorId');
      
      final response = await apiService.visionService.getVisionsByCreator(creatorId);
      _logger.info('API response received for creator: $creatorId');
      
      if (!mounted) return;
      
      // Log response for debugging
      _logger.info('Response for creator $creatorId: ${response.toString().substring(0, min(100, response.toString().length))}...');
      
      // Always set these states regardless of response content
      setState(() {
        _loadingCreatorVisions[creatorId] = false;
        _hasLoadedVisions[creatorId] = true;
      });
      
      // Handle error responses
      if (response.containsKey('error') && response['error'] == true) {
        _logger.warning('Error in API response for creator $creatorId: ${response['message']}');
        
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
          _creatorVisions[creatorId] = [];
          
          // Only set global network error for network-related issues
          if (isNetworkError) {
            _hasNetworkError = true;
            _errorMessage = "We're having trouble connecting to the network";
          }
        });
        
        // Set up automatic retry for network errors
        if (isNetworkError) {
          _setupNetworkErrorAutoRetry();
        }
        
        return;
      }
      
      // Handle missing results
      if (!response.containsKey('results') || response['results'] == null) {
        _logger.warning('No results in API response for creator $creatorId');
        setState(() {
          _creatorVisions[creatorId] = [];
        });
        return;
      }
      
      // Parse visions from response
      List<Vision> visions = [];
      try {
        final resultsList = response['results'] as List;
        _logger.info('Found ${resultsList.length} visions for creator $creatorId');
        
        visions = resultsList.map((data) => Vision.fromJson(data)).toList();
        _logger.info('Successfully parsed ${visions.length} visions for creator $creatorId');
        
        setState(() {
          _creatorVisions[creatorId] = visions;
        });
      } catch (e) {
        _logger.warning('Error parsing visions for creator $creatorId: $e');
        setState(() {
          _creatorVisions[creatorId] = [];
        });
      }
    } catch (e) {
      _logger.warning('Error fetching visions for creator $creatorId: $e');
      
      // Check if this is a network error
      final errorString = e.toString().toLowerCase();
      final isNetworkError = errorString.contains('network error') || 
                             errorString.contains('socket') || 
                             errorString.contains('connection') ||
                             errorString.contains('host lookup') ||
                             errorString.contains('dns');
      
      if (mounted) {
        setState(() {
          _creatorVisions[creatorId] = [];
          _loadingCreatorVisions[creatorId] = false;
          _hasLoadedVisions[creatorId] = true;
          
          // Only set global network error for network-related issues
          if (isNetworkError) {
            _hasNetworkError = true;
            _errorMessage = "We're having trouble connecting to the network";
          }
        });
        
        // Set up automatic retry for network errors
        if (isNetworkError) {
          _setupNetworkErrorAutoRetry();
        }
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
}
