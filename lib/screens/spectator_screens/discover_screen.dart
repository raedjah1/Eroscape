import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/hashtag.dart';
import 'package:pov/screens/spectator_screens/watch_vision_screen.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:pov/widgets/creator/CreatorCard.dart';
import 'package:pov/widgets/creator/ShimmerCreatorCard.dart';
import 'package:pov/widgets/hashtag/PlaceholderHashtagButton.dart';
import 'package:pov/widgets/visions/VisionCard.dart';
import 'package:pov/widgets/visions/ShimmerVisionCard.dart';
import 'package:provider/provider.dart';
import 'package:pov/widgets/hashtag/HashtagButton.dart';
import '../../models/visions.dart';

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
  int _currentPage = 1;
  String? _selectedInterest;
  late ScrollController _scrollController;
  bool _showHashtags = true;
  late APIIntegrationService apiService;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    apiService = Provider.of<APIIntegrationService>(context, listen: false);
    _initializeData();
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
      _trendingVisions = [];
      _popularCreators = [];
      _popularInterests = [];
      _isLoadingCreators = true;
      _isLoadingVisions = true;
      _isLoadingInterests = true;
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

    if (_scrollController.position.pixels ==
        _scrollController.position.maxScrollExtent) {
      _fetchTrendingVisions();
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load interests')),
        );
      }
    }
  }

  Future<void> _fetchPopularInterests() async {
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
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load popular interests')),
        );
      }
    }
  }

  Future<void> _fetchPopularCreators() async {
    try {
      final creators = await apiService.profileService.getPopularCreators();
      if (mounted) {
        setState(() {
          _popularCreators = creators;
          _isLoadingCreators = false;
        });
      }
    } catch (e) {
      print('Error fetching popular creators: $e');
      if (mounted) {
        setState(() {
          _isLoadingCreators = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load popular creators')),
        );
      }
    }
  }

  Future<void> _fetchTrendingVisions() async {
    if (_isLoadingMoreVisions) return;

    setState(() {
      _isLoadingMoreVisions = true;
    });

    try {
      final response = await apiService.visionService.getTrendingVisions(
        page: _currentPage,
        interest: _selectedInterest,
      );

      if (!response.containsKey('results')) {
        throw Exception('Invalid response format or empty response.');
      }

      final List<dynamic> results = response['results'];

      if (results.isEmpty) {
        if (mounted) {
          setState(() {
            _isLoadingMoreVisions = false;
          });
        }
        return;
      }

      if (mounted) {
        setState(() {
          if (_currentPage == 1) {
            _trendingVisions =
                results.map((data) => Vision.fromJson(data)).toList();
          } else {
            _trendingVisions.addAll(
              results.map((data) => Vision.fromJson(data)).toList(),
            );
          }
          _currentPage++;
          _isLoadingVisions = false;
          _isLoadingMoreVisions = false;
        });
      }
    } catch (error) {
      print('Error fetching trending visions: $error');
      if (mounted) {
        setState(() {
          _isLoadingVisions = false;
          _isLoadingMoreVisions = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load visions')),
        );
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
      _currentPage = 1;
      _trendingVisions = [];
    });
    _fetchTrendingVisions();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);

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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Popular Hashtags',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          // TODO: Implement see more functionality
                        },
                        child: Text(
                          'See more',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _isLoadingInterests
                      ? Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: List.generate(
                            6,
                            (index) => const PlaceholderHashtagButton(),
                          ),
                        )
                      : Center(
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 10,
                            runSpacing: 10,
                            children: _popularInterests.map((hashtag) {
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
                      Text(
                        'Popular Creators',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          // TODO: Implement see more functionality
                        },
                        child: Text(
                          'See more',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 240,
                    child: _isLoadingCreators
                        ? _buildCreatorLoadingIndicator()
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
                      Text(
                        'Trending Visions',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          // TODO: Implement see more functionality
                        },
                        child: Text(
                          'See more',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),

          if (_trendingVisions.isNotEmpty) ...[
            // Visions List
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    if (index == _trendingVisions.length) {
                      return _isLoadingMoreVisions
                          ? ShimmerVisionCard()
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
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                  childCount: _trendingVisions.length + 1,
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
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _popularCreators.length,
      itemBuilder: (context, index) {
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

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
}
