import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pov/models/hashtag.dart';
import 'package:provider/provider.dart';
import '../../models/creator.dart';
import '../../models/visions.dart';
import '../../services/api/api_integration_service.dart';
import '../../widgets/subscriptions/MiniSubscribtionCard.dart';
import '../../widgets/visions/TrendingVisionCard.dart';
import '../../widgets/hashtag/HomeHashtagButton.dart';
import '../../widgets/hashtag/PlaceholderHashtagButton.dart';
import 'dart:math';
import '../../widgets/creator/CreatorCard.dart';
import '../../widgets/creator/ShimmerCreatorCard.dart';

// Add this extension at the top of the file, after the imports
extension OffsetExtension on Offset {
  Offset normalize() {
    final magnitude = distance;
    return magnitude > 0 ? this / magnitude : Offset.zero;
  }
}

class SubscriptionsScreen extends StatefulWidget {
  const SubscriptionsScreen({super.key});

  @override
  _SubscriptionsScreenState createState() => _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends State<SubscriptionsScreen> {
  List<Creator> _subscribedCreators = [];
  List<Creator> _popularCreators = [];
  Map<int, List<Vision>> _creatorVisions = {};
  bool _isLoading = true;
  bool _isLoadingMore = false;
  int _currentPage = 1;
  final int _perPage = 10;

  // Add animation controller and positions for bouncing effect
  late AnimationController _bouncingController;
  late List<Offset> _positions;
  final Random _random = Random();
  List<HashTag> _hashtags = [];
  bool _isLoadingHashtags = true;
  String? _selectedInterest;
  final double _circleRadius =
      40.0; // Define circle size for collision detection

  @override
  void initState() {
    super.initState();
    _fetchSubscribedCreators();
    _fetchUserInterests();
  }

  Future<void> _onRefresh() async {
    setState(() {
      _isLoading = true;
      _currentPage = 1;
      _subscribedCreators = [];
      _popularCreators = [];
      _creatorVisions = {};
      _hashtags = [];
      _isLoadingHashtags = true;
      _selectedInterest = null;
    });

    await Future.wait([
      _fetchSubscribedCreators(),
      _fetchUserInterests(),
      _fetchPopularCreators()
    ]);
  }

  Future<void> _fetchPopularCreators() async {
    final apiService =
        Provider.of<APIIntegrationService>(context, listen: false);
    try {
      final creators = await apiService.profileService.getPopularCreators();
      setState(() {
        _popularCreators = creators;
        _isLoading = false;
      });
    } catch (e) {
      print('Error fetching popular creators: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchUserInterests() async {
    final apiService =
        Provider.of<APIIntegrationService>(context, listen: false);
    try {
      final interests = await apiService.profileService.getUserInterests();
      setState(() {
        _hashtags = interests;
        _isLoadingHashtags = false;
      });
    } catch (e) {
      print('Error fetching user interests: $e');
      setState(() {
        _isLoadingHashtags = false;
      });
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
    _fetchPopularCreators(); // Refresh popular creators with selected interest
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: Column(
        children: [
          _buildHashtagBar(),
          Expanded(
            child: _isLoading
                ? _buildShimmerGrid()
                : _subscribedCreators.isEmpty
                    ? _buildPopularCreatorsGrid()
                    : SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildSectionTitle('Subscribed Creators'),
                            _buildSubscribedCreators(),
                            _buildFeaturedVisions(),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildPopularCreatorsGrid() {
    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification scrollInfo) {
        if (!_isLoadingMore &&
            scrollInfo.metrics.pixels == scrollInfo.metrics.maxScrollExtent) {
          _fetchMorePopularCreators();
          return true;
        }
        return false;
      },
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.6,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
        ),
        itemCount: _popularCreators.length + (_isLoadingMore ? 2 : 0),
        itemBuilder: (context, index) {
          if (index >= _popularCreators.length) {
            return const ShimmerCreatorCard();
          }
          return CreatorCard(
            creator: _popularCreators[index],
            onSubscribe: () {
              // Handle subscribe action
              print('Subscribe to: ${_popularCreators[index].username}');
            },
          );
        },
      ),
    );
  }

  Widget _buildShimmerGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.75,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: 6, // Show 6 shimmer cards while loading
      itemBuilder: (context, index) => const ShimmerCreatorCard(),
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

      setState(() {
        _popularCreators.addAll(creators);
        _isLoadingMore = false;
      });
    } catch (e) {
      print('Error fetching more popular creators: $e');
      setState(() {
        _isLoadingMore = false;
      });
    }
  }

  Widget _buildSubscribedCreators() {
    return SizedBox(
      height: 120,
      child: NotificationListener<ScrollNotification>(
        onNotification: (ScrollNotification scrollInfo) {
          if (!_isLoadingMore &&
              scrollInfo.metrics.pixels == scrollInfo.metrics.maxScrollExtent) {
            setState(() {
              _isLoadingMore = true;
              _currentPage++;
            });
            _fetchSubscribedCreators(page: _currentPage);
            return true;
          }
          return false;
        },
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: _subscribedCreators.length + (_isLoadingMore ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == _subscribedCreators.length) {
              return const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.0),
                child: CircularProgressIndicator(),
              );
            }
            final creator = _subscribedCreators[index];
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: MiniSubscriptionCard(
                creator: creator,
                onUnsubscribe: () {
                  print('Unsubscribed from: ${creator.username}');
                },
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFeaturedVisions() {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _subscribedCreators.length,
      itemBuilder: (context, index) {
        final creator = _subscribedCreators[index];
        final visions = _creatorVisions[creator.pk] ?? [];
        return visions.isNotEmpty
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 8.0, top: 8.0),
                    child: CircleAvatar(
                      backgroundImage: creator.profilePicUrl != null &&
                              creator.profilePicUrl!.isNotEmpty
                          ? NetworkImage(creator.profilePicUrl!)
                          : const AssetImage(
                                  'assets/images/default_profile.png')
                              as ImageProvider,
                      radius: 16, // Small profile picture
                      onBackgroundImageError: (error, stackTrace) {
                        print('Error loading profile picture: $error');
                      },
                    ),
                  ),
                  SizedBox(
                    height: 200, // Height for horizontal scroll visions
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: visions.length,
                      itemBuilder: (context, visionIndex) {
                        final vision = visions[visionIndex];
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          child: TrendingVisionCard(
                            vision: vision,
                            onPressed: () {
                              print('Vision selected: ${vision.title}');
                            },
                            onShare: () {
                              // Handle share action
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ],
              )
            : const SizedBox.shrink();
      },
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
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
    if (_hashtags.isEmpty) {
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

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _fetchSubscribedCreators({int page = 1}) async {
    final apiService =
        Provider.of<APIIntegrationService>(context, listen: false);
    try {
      final creators = await apiService.subscriptionsService
          .getSubscribedCreators(page: page, perPage: _perPage);
      setState(() {
        if (page == 1) {
          _subscribedCreators = creators;
        } else {
          _subscribedCreators.addAll(creators);
        }
        _isLoading = false;
        _isLoadingMore = false;
      });

      // If no subscriptions, fetch popular creators
      if (_subscribedCreators.isEmpty) {
        await _fetchPopularCreators();
      } else {
        // Fetch visions for subscribed creators
        for (var creator in _subscribedCreators) {
          await _fetchVisionsByCreator(creator.pk);
        }
      }
    } catch (e) {
      print('Error fetching subscribed creators: $e');
      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  Future<void> _fetchVisionsByCreator(int creatorId) async {
    final apiService =
        Provider.of<APIIntegrationService>(context, listen: false);
    try {
      final response =
          await apiService.visionService.getVisionsByCreator(creatorId);
      if (response.containsKey('results')) {
        List<Vision> visions = (response['results'] as List)
            .map((data) => Vision.fromJson(data))
            .toList();
        setState(() {
          _creatorVisions[creatorId] = visions;
        });
      } else {
        print('No visions found for creator $creatorId');
      }
    } catch (e) {
      print('Error fetching visions for creator $creatorId: $e');
    }
  }
}
