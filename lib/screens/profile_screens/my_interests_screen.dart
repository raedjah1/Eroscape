import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shimmer/shimmer.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/models/hashtag.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';
import 'package:pov/widgets/common/EmptyStateWidget.dart';
import 'package:pov/widgets/network/NetworkErrorWidget.dart';
import 'package:pov/widgets/visions/VisionCard.dart';
import 'package:pov/widgets/visions/ShimmerVisionCard.dart';
import 'package:pov/screens/spectator_screens/watch_vision_screen.dart';

class MyInterestsScreen extends StatefulWidget {
  const MyInterestsScreen({super.key});

  @override
  State<MyInterestsScreen> createState() => _MyInterestsScreenState();
}

class _MyInterestsScreenState extends State<MyInterestsScreen> with TickerProviderStateMixin {
  late TabController _tabController;
  List<HashTag> _userInterests = [];
  Map<String, List<Vision>> _interestVisions = {};
  Map<String, bool> _isLoadingVisions = {};
  Map<String, bool> _hasNetworkError = {};
  Map<String, String> _errorMessages = {};
  Map<String, bool> _noVisionsFound = {};
  bool _isLoadingInterests = true;
  bool _hasInterestsError = false;
  String _interestsErrorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadUserInterests();
  }

  Future<void> _loadUserInterests() async {
    setState(() {
      _isLoadingInterests = true;
      _hasInterestsError = false;
    });

    try {
      final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
      final interests = profileProvider.interests;
      
      if (interests.isEmpty) {
        // Handle case where user has no interests
        setState(() {
          _isLoadingInterests = false;
          _userInterests = [];
        });
        return;
      }
      
      setState(() {
        _userInterests = interests;
        _tabController = TabController(length: interests.length, vsync: this);
        _tabController.addListener(_handleTabChange);
      });
      
      // Preload visions for the first interest
      if (interests.isNotEmpty) {
        _fetchVisionsForInterest(interests[0].name);
      }
    } catch (e) {
      setState(() {
        _hasInterestsError = true;
        _interestsErrorMessage = 'Failed to load your interests';
      });
    } finally {
      setState(() {
        _isLoadingInterests = false;
      });
    }
  }

  void _handleTabChange() {
    if (!_tabController.indexIsChanging) {
      final currentInterest = _userInterests[_tabController.index].name;
      _fetchVisionsForInterest(currentInterest);
    }
  }

  Future<void> _fetchVisionsForInterest(String interest) async {
    // Skip if already loaded or loading
    if (_interestVisions.containsKey(interest) || (_isLoadingVisions[interest] ?? false)) {
      return;
    }

    setState(() {
      _isLoadingVisions[interest] = true;
      _hasNetworkError[interest] = false;
      _noVisionsFound[interest] = false;
    });

    try {
      final visionProvider = Provider.of<VisionProvider>(context, listen: false);
      final visions = await visionProvider.getTrendingVisions(interest: interest);
      
      setState(() {
        _interestVisions[interest] = visions;
        _isLoadingVisions[interest] = false;
        _noVisionsFound[interest] = visions.isEmpty;
      });
    } catch (e) {
      setState(() {
        _hasNetworkError[interest] = true;
        _errorMessages[interest] = 'Failed to load visions for #$interest';
        _isLoadingVisions[interest] = false;
      });
    }
  }

  Future<void> _onRefresh() async {
    final currentInterest = _userInterests[_tabController.index].name;
    
    setState(() {
      // Clear the visions for current interest
      _interestVisions.remove(currentInterest);
      _isLoadingVisions[currentInterest] = false;
      _hasNetworkError[currentInterest] = false;
      _noVisionsFound[currentInterest] = false;
    });
    
    await _fetchVisionsForInterest(currentInterest);
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabChange);
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingInterests) {
      return const _LoadingScreen();
    }

    if (_hasInterestsError) {
      return _ErrorScreen(
        message: _interestsErrorMessage,
        onRetry: _loadUserInterests,
      );
    }

    if (_userInterests.isEmpty) {
      return const _NoInterestsScreen();
    }

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            _buildAppBar(context, innerBoxIsScrolled),
          ];
        },
        body: RefreshIndicator(
          onRefresh: _onRefresh,
          child: TabBarView(
            controller: _tabController,
            children: _userInterests.map((interest) {
              return _InterestTabContent(
                interest: interest.name,
                visions: _interestVisions[interest.name] ?? [],
                isLoading: _isLoadingVisions[interest.name] ?? false,
                hasError: _hasNetworkError[interest.name] ?? false,
                errorMessage: _errorMessages[interest.name] ?? '',
                noVisionsFound: _noVisionsFound[interest.name] ?? false,
                onRetry: () => _fetchVisionsForInterest(interest.name),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  SliverAppBar _buildAppBar(BuildContext context, bool innerBoxIsScrolled) {
    final theme = Theme.of(context);
    
    return SliverAppBar(
      expandedHeight: 120.0,
      floating: true,
      pinned: true,
      backgroundColor: theme.scaffoldBackgroundColor,
      leading: IconButton(
        icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface),
        onPressed: () => Navigator.of(context).pop(),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                theme.colorScheme.primary.withOpacity(0.1),
                theme.scaffoldBackgroundColor,
              ],
            ),
          ),
        ),
        title: Padding(
          padding: const EdgeInsets.only(left: 16.0),
          child: LocalizedText(
            AppStrings.myInterests,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        titlePadding: const EdgeInsets.only(left: 72, bottom: 16),
      ),
      bottom: TabBar(
        controller: _tabController,
        isScrollable: true,
        tabs: _userInterests.map((interest) {
          return _buildInterestTab(context, interest.name);
        }).toList(),
        indicatorColor: theme.colorScheme.primary,
        labelColor: theme.colorScheme.primary,
        unselectedLabelColor: theme.colorScheme.onSurface.withOpacity(0.7),
        indicatorSize: TabBarIndicatorSize.label,
      ),
    );
  }

  Widget _buildInterestTab(BuildContext context, String interest) {
    final theme = Theme.of(context);
    final visionCount = _interestVisions[interest]?.length ?? 0;
    final hasVisions = _interestVisions.containsKey(interest) && !(_isLoadingVisions[interest] ?? false);
    
    return Tab(
      child: Row(
        children: [
          Text('#$interest'),
          if (hasVisions) ...[
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                visionCount.toString(),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InterestTabContent extends StatelessWidget {
  final String interest;
  final List<Vision> visions;
  final bool isLoading;
  final bool hasError;
  final String errorMessage;
  final bool noVisionsFound;
  final VoidCallback onRetry;

  const _InterestTabContent({
    required this.interest,
    required this.visions,
    required this.isLoading,
    required this.hasError,
    required this.errorMessage,
    required this.noVisionsFound,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return _buildLoadingState();
    }

    if (hasError) {
      return NetworkErrorWidget(
        onRetry: onRetry,
        message: errorMessage,
        title: 'Connection Error',
      );
    }

    if (noVisionsFound) {
      return _buildEmptyState(context);
    }

    return _buildVisionsList(context);
  }

  Widget _buildLoadingState() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 3,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) => const ShimmerVisionCard(),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return EmptyStateWidget(
      icon: Icons.videocam_off_outlined,
      message: 'No Visions Found',
      secondaryMessage: 'We couldn\'t find any visions for #$interest yet',
      actionText: 'Refresh',
      onAction: onRetry,
    );
  }

  Widget _buildVisionsList(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: visions.length,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final vision = visions[index];
        return VisionCard(
          vision: vision,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => WatchVisionScreen(
                  visions: visions,
                  initialIndex: index,
                  enableRecommendations: true,
                ),
              ),
            );
          },
        ).animate().fadeIn(duration: 300.ms, delay: (50 * index).ms);
      },
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const LocalizedText(AppStrings.myInterests),
      ),
      body: Column(
        children: [
          const SizedBox(height: 16),
          Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: 5,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) => const ShimmerVisionCard(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorScreen extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorScreen({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const LocalizedText(AppStrings.myInterests),
      ),
      body: NetworkErrorWidget(
        onRetry: onRetry,
        message: message,
        title: 'Connection Error',
      ),
    );
  }
}

class _NoInterestsScreen extends StatelessWidget {
  const _NoInterestsScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const LocalizedText(AppStrings.myInterests),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: EmptyStateWidget(
        icon: Icons.tag,
        message: 'No Interests Yet',
        secondaryMessage: 'Add some interests to see related content here',
        actionText: 'Explore Interests',
        onAction: () {
          Navigator.of(context).pop();
          // Add navigation to explore interests screen
          // Navigator.of(context).push(MaterialPageRoute(builder: (context) => const ExploreInterestsScreen()));
        },
      ),
    );
  }
} 