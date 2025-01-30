import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pov/models/hashtag.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:logging/logging.dart';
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
import '../spectator_screens/watch_vision_screen.dart';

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

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    await Future.wait([
      _fetchSubscribedCreators(),
      _fetchUserInterests(),
      _fetchPopularCreators()
    ]);
  }

  void _onScroll() {
    if (_scrollController.position.pixels ==
        _scrollController.position.maxScrollExtent) {
      _fetchMorePopularCreators();
    }
  }

  Future<void> _onRefresh() async {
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
    });

    await _loadInitialData();
  }

  Future<void> _fetchPopularCreators() async {
    final apiService =
        Provider.of<APIIntegrationService>(context, listen: false);
    try {
      final creators = await apiService.profileService.getPopularCreators();
      if (mounted) {
        setState(() {
          _popularCreators = creators;
        });
      }
    } catch (e) {
      _logger.warning('Error fetching popular creators: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load popular creators')),
        );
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load interests')),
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
    });
    _fetchPopularCreators();
  }

  void _onCreatorSelected(int creatorId) {
    setState(() {
      if (_selectedCreatorId == creatorId) {
        _selectedCreatorId = null;
      } else {
        _selectedCreatorId = creatorId;
        if (!_hasLoadedVisions[creatorId]!) {
          _loadingCreatorVisions[creatorId] = true;
        }
      }
    });
    _fetchVisionsByCreator(creatorId);
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (_isLoading) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Subscribed Creators',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    TextButton(
                      onPressed: () {
                        // TODO: Implement see more functionality
                      },
                      child: Text(
                        'See more',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
                        _logger.info(
                            'Subscribe to: ${_popularCreators[index].username}');
                      },
                    );
                  },
                  childCount:
                      _popularCreators.length + (_isLoadingMore ? 2 : 0),
                ),
              ),
            )
          ] else ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 16),
                      child: Text(
                        'Subscribed Creators',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        // TODO: Implement see more functionality
                      },
                      child: Text(
                        'See more',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
                            child: CircleAvatar(
                              backgroundImage: creator.profilePicUrl != null &&
                                      creator.profilePicUrl!.isNotEmpty
                                  ? NetworkImage(creator.profilePicUrl!)
                                  : const AssetImage(
                                          'assets/images/default_profile.png')
                                      as ImageProvider,
                              radius: 16,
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
                                  vertical: 12, horizontal: 16),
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
                                    Icons.content_paste_off_rounded,
                                    size: 32,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withOpacity(0.7),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'No content from this creator yet',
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
        children: List.generate(
          5,
          (index) => const Padding(
            padding: EdgeInsets.only(right: 8),
            child: PlaceholderHashtagButton(),
          ),
        ),
      ),
    );
  }

  Widget _buildHashtagList() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: _hashtags.map((hashtag) {
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: HomeHashtagButton(
              hashtag: hashtag.name,
              isSelected: _selectedInterest == hashtag.name,
              onPressed: () => _onInterestSelected(hashtag.name),
            ),
          );
        }).toList(),
      ),
    );
  }

  Future<void> _fetchMorePopularCreators() async {
    if (_isLoadingMore) return;

    setState(() {
      _isLoadingMore = true;
    });

    try {
      final apiService =
          Provider.of<APIIntegrationService>(context, listen: false);
      final creators = await apiService.profileService.getPopularCreators();

      if (mounted) {
        setState(() {
          _popularCreators.addAll(creators);
          _isLoadingMore = false;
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
      final creators = await apiService.subscriptionsService
          .getSubscribedCreators(page: page, perPage: _perPage);

      if (mounted) {
        setState(() {
          if (page == 1) {
            _subscribedCreators = creators;
          } else {
            _subscribedCreators.addAll(creators);
          }
        });

        if (_subscribedCreators.isEmpty) {
          await _fetchPopularCreators();
          setState(() {
            _isLoading = false;
            _isLoadingMore = false;
          });
        } else {
          await Future.wait(_subscribedCreators
              .map((creator) => _fetchVisionsByCreator(creator.pk)));
          setState(() {
            _isLoading = false;
            _isLoadingMore = false;
          });
        }
      }
    } catch (e) {
      _logger.warning('Error fetching subscribed creators: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  Future<void> _fetchVisionsByCreator(int creatorId) async {
    if (_loadingCreatorVisions[creatorId] ?? false) return;

    setState(() {
      _loadingCreatorVisions[creatorId] = true;
    });

    final apiService =
        Provider.of<APIIntegrationService>(context, listen: false);
    try {
      final response =
          await apiService.visionService.getVisionsByCreator(creatorId);
      if (!response.containsKey('error') && mounted) {
        List<Vision> visions = (response['results'] as List)
            .map((data) => Vision.fromJson(data))
            .toList();
        setState(() {
          _creatorVisions[creatorId] = visions;
          _loadingCreatorVisions[creatorId] = false;
          _hasLoadedVisions[creatorId] = true;
        });
      }
    } catch (e) {
      _logger.warning('Error fetching visions for creator $creatorId: $e');
      if (mounted) {
        setState(() {
          _loadingCreatorVisions[creatorId] = false;
          _hasLoadedVisions[creatorId] = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
}
