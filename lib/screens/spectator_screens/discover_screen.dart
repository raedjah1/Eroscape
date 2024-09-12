import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/screens/spectator_screens/watch_vision_screen.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:pov/widgets/creator/CreatorCard.dart';
import 'package:pov/widgets/creator/ShimmerCreatorCard.dart';
import 'package:pov/widgets/visions/ShimmerTrendingVisionCard.dart'; // Import the shimmer widget
import 'package:provider/provider.dart';

import '../../models/visions.dart';
import '../../widgets/visions/TrendingVisionCard.dart';

class DiscoverScreen extends StatefulWidget {
  @override
  _DiscoverScreenState createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  List<Creator> _popularCreators = [];
  List<Vision> _trendingVisions = [];
  bool _isLoadingCreators = true;
  bool _isLoadingVisions = true;

  @override
  void initState() {
    super.initState();
    _fetchPopularCreators();
    _fetchTrendingVisions();
  }

  Future<void> _fetchPopularCreators() async {
    final apiService = Provider.of<APIIntegrationService>(context, listen: false);
    try {
      final creators = await apiService.profileService.getPopularCreators();
      setState(() {
        _popularCreators = creators;
        _isLoadingCreators = false;
      });
    } catch (e) {
      print('Error fetching popular creators: $e');
      setState(() {
        _isLoadingCreators = false;
      });
    }
  }

  Future<void> _fetchTrendingVisions() async {
    final apiService = Provider.of<APIIntegrationService>(context, listen: false);
    try {
      final result = await apiService.visionService.getTrendingVisions();
      if (result['error'] != true) {
        setState(() {
          _trendingVisions = (result['results'] as List)
              .map((data) => Vision.fromJson(data))
              .toList();
          _isLoadingVisions = false;
        });
      } else {
        setState(() {
          _isLoadingVisions = false;
        });
      }
    } catch (e) {
      print('Error fetching trending visions: $e');
      setState(() {
        _isLoadingVisions = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        _buildPopularCreatorsSection(),
        _buildTrendingVisionsSection(),
        // Add other sections here (e.g., recommended, etc.)
      ],
    );
  }

  Widget _buildPopularCreatorsSection() {
    final theme = Theme.of(context);

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Popular Creators',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 16.0),
            SizedBox(
              height: 250.0, // Adjust height based on card size
              child: _isLoadingCreators
                  ? ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: 5, // Number of shimmer cards
                itemBuilder: (context, index) => const ShimmerCreatorCard(),
              )
                  : _popularCreators.isNotEmpty
                  ? ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _popularCreators.length,
                itemBuilder: (context, index) {
                  final creator = _popularCreators[index];
                  return CreatorCard(
                    creator: creator,
                    onSubscribe: () {
                      print('Subscribed to: ${creator.username}');
                    },
                  );
                },
              )
                  : Center(
                child: Text(
                  'No popular creators found.',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrendingVisionsSection() {
    final theme = Theme.of(context);

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Trending Visions',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 16.0),
            SizedBox(
              height: 250.0, // Adjust height based on card size
              child: _isLoadingVisions
                  ? ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: 5, // Number of shimmer cards
                itemBuilder: (context, index) => const ShimmerTrendingVisionCard(), // Use the ShimmerTrendingVisionCard here
              )
                  : _trendingVisions.isNotEmpty
                  ? ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _trendingVisions.length,
                itemBuilder: (context, index) {
                  final vision = _trendingVisions[index];
                  return TrendingVisionCard(
                    vision: vision,
                    onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => WatchVisionScreen(
                          singleVision: vision,
                          enableRecommendations: true,
                        ),
                        ),
                      );
                    },
                    onShare: () {},
                  );
                },
              )
                  : Center(
                child: Text(
                  'No trending visions found.',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
