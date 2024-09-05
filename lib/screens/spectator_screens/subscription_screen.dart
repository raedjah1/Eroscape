import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import '../../models/creator.dart';
import '../../services/api/api_integration_service.dart';
import '../../widgets/subscriptions/MiniSubscribtionCard.dart';

class SubscriptionsScreen extends StatefulWidget {
  @override
  _SubscriptionsScreenState createState() => _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends State<SubscriptionsScreen> {
  List<Creator> _subscribedCreators = [];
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
    } catch (e) {
      print('Error fetching subscribed creators: $e');
      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _isLoading
        ? _buildShimmerLoading()
        : _subscribedCreators.isNotEmpty
        ? Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Subscribed Creators'),
        SizedBox(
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
        ),
      ],
    )
        : _buildEmptyState();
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

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'You haven\'t subscribed to any creators yet.',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () {
              // Action to explore creators or suggestions
            },
            child: const Text('Explore Creators'),
          ),
        ],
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

// Shimmer loading state for MiniSubscriptionCard
class ShimmerMiniSubscriptionCard extends StatelessWidget {
  const ShimmerMiniSubscriptionCard({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Shimmer.fromColors(
      baseColor: theme.cardColor.withOpacity(0.5),
      highlightColor: theme.cardColor.withOpacity(0.3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10.0,
            height: 70.0,
            decoration: BoxDecoration(
              color: theme.cardColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(height: 8.0),
          Container(
            width: 24.0,
            height: 24.0,
            decoration: BoxDecoration(
              color: theme.cardColor,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }
}
