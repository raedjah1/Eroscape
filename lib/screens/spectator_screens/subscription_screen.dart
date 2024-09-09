import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import '../../models/creator.dart';
import '../../models/visions.dart';
import '../../services/api/api_integration_service.dart';
import '../../widgets/subscriptions/MiniSubscribtionCard.dart';
import '../../widgets/subscriptions/ShimmerMiniSubscriptionCard.dart';
import '../../widgets/visions/TrendingVisionCard.dart'; // Assuming this widget exists

class SubscriptionsScreen extends StatefulWidget {
  @override
  _SubscriptionsScreenState createState() => _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends State<SubscriptionsScreen> {
  List<Creator> _subscribedCreators = [];
  Map<int, List<Vision>> _creatorVisions = {}; // Visions for each creator
  bool _isLoading = true;
  bool _isLoadingMore = false;
  int _currentPage = 1;
  final int _perPage = 10;

  @override
  void initState() {
    super.initState();
    _fetchSubscribedCreators();
  }

  Future<void> _fetchSubscribedCreators({int page = 1}) async {
    final apiService = Provider.of<APIIntegrationService>(context, listen: false);
    try {
      final creators = await apiService.subscriptionsService.getSubscribedCreators(page: page, perPage: _perPage);
      setState(() {
        if (page == 1) {
          _subscribedCreators = creators;
        } else {
          _subscribedCreators.addAll(creators); // For pagination, add more creators
        }
        _isLoading = false;
        _isLoadingMore = false;
      });
      // Fetch visions for each creator after fetching creators
      for (var creator in _subscribedCreators) {
        await _fetchVisionsByCreator(creator.pk);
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
    final apiService = Provider.of<APIIntegrationService>(context, listen: false);
    try {
      final response = await apiService.visionService.getVisionsByCreator(creatorId);
      if (response != null && response.containsKey('results')) {
        List<Vision> visions = (response['results'] as List).map((data) => Vision.fromJson(data)).toList();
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

  @override
  Widget build(BuildContext context) {
    return _isLoading
        ? _buildShimmerLoading()
        : SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Subscribed Creators'),
          _buildSubscribedCreators(),
          _buildFeaturedVisions(),
        ],
      ),
    );
  }

  Widget _buildSubscribedCreators() {
    return SizedBox(
      height: 120,
      child: NotificationListener<ScrollNotification>(
        onNotification: (ScrollNotification scrollInfo) {
          if (!_isLoadingMore && scrollInfo.metrics.pixels == scrollInfo.metrics.maxScrollExtent) {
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
                backgroundImage: creator.profilePicUrl != null && creator.profilePicUrl!.isNotEmpty
                    ? NetworkImage(creator.profilePicUrl!)
                    : const AssetImage('assets/images/default_profile.png') as ImageProvider,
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

  Widget _buildShimmerLoading() {
    return SizedBox(
      height: 120,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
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
}
