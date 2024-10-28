import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/widgets/analytics/analytics_chart_card.dart.dart';
import 'package:pov/widgets/analytics/dashboard_analytics_card.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/widgets/creator/creator_vision_card.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  _AnalyticsScreenState createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _currentPage = 0;
  String _selectedTimeRange = 'Last 30 days';
  Map<String, dynamic> _analyticsData = {};
  int _visionsCurrentPage = 1;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchAnalyticsData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchAnalyticsData() async {
    final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
    int timeSpan = 30;
    switch (_selectedTimeRange) {
      case 'Last 7 days':
        timeSpan = 7;
        break;
      case 'Today':
        timeSpan = 1;
        break;
    }
    final analytics = await profileProvider.getDetailedAnalytics(timeSpan: timeSpan);
    setState(() {
      _analyticsData = analytics;
    });
  }

  Future<List<Vision>?> _loadVisions() async {
    final visionProvider = context.read<VisionProvider>();
    final profileProvider = context.read<ProfileProvider>();
    final creatorId = profileProvider.creator?.pk;
    if (creatorId != null) {
      final visions = await visionProvider.getVisionsByCreator(creatorId, page: _visionsCurrentPage);
      _visionsCurrentPage++;
      return visions;
    }
    
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(64),
        child: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Overview', height: 64,),
            Tab(text: 'Audience', height: 64,),
          ],
          indicatorColor: Theme.of(context).colorScheme.primary,
          labelColor: Theme.of(context).colorScheme.primary,
          unselectedLabelColor: Colors.white,
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOverviewTab(),
          _buildAudienceTab(),
        ],
      ),
    );
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'Summary',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontFamily: AppFonts.gilroyBold),
            ),
          ),
          Container(
            height: 356,
            child: PageView.builder(
              itemCount: 5,
              onPageChanged: (int page) {
                setState(() {
                  _currentPage = page;
                });
              },
              itemBuilder: (context, index) {
                List<String> titles = ['Total Views', 'New Subscriptions', 'Total Revenue', 'Engagement Rate', 'Average Watch Duration'];
                List<String> keys = ['total_views', 'new_subscriptions', 'total_revenue', 'engagement_rate', 'avg_session_duration'];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: AnalyticsChartCard(
                    title: titles[index],
                    spots: _generateSpots(keys[index]),
                    timeRanges: const ['Last 30 days', 'Last 7 days', 'Today'],
                    onTimeRangeChanged: (String newRange) {
                      setState(() {
                        _selectedTimeRange = newRange;
                      });
                      _fetchAnalyticsData();
                    },
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: _buildPageIndicator(),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: _buildTopPOVs(),
          ),
        ],
      ),
    );
  }

  Widget _buildPageIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        5,
        (index) => Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color:
                _currentPage == index ? const Color(0xFF9CCC65) : Colors.grey,
          ),
        ),
      ),
    );
  }

  Widget _buildAudienceTab() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Insights',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontFamily: AppFonts.gilroyBold),
            ),
            const SizedBox(height: 16),
            _buildInsightCard('Age', _analyticsData['age_breakdown'] ?? []),
            const SizedBox(height: 16),
            _buildInsightCard('Gender', _analyticsData['gender_breakdown'] ?? []),
            const SizedBox(height: 16),
            _buildInsightCard('Geographics', _analyticsData['top_countries'] ?? []),
          ],
        ),
      ),
    );
  }

  Widget _buildTopPOVs() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Top POVs',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontFamily: AppFonts.gilroyBold),
            ),
            TextButton(
              onPressed: () {
                // Handle See more
              },
              child: const Text(
                'See more',
                style: TextStyle(
                    color: Color(0xFF9CCC65),
                    fontFamily: AppFonts.gilroyMedium),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FutureBuilder<List<Vision>?>(
          future: _loadVisions(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error}'));
            }
            final visions = snapshot.data ?? [];
            return Column(
              children: visions.take(2).map((vision) => 
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: CreatorVisionCard(
                    vision: vision,
                    onTap: () {
                      // Navigate to vision details screen
                    },
                  ),
                )
              ).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildInsightCard(String title, List<Map<String, dynamic>> data) {
    return DashboardAnalyticsCard(
      items: data
          .map((item) => DashboardAnalyticsItem(
                label: item.keys.first,
                value: '${item.values.first}%',
              ))
          .toList(),
      timeRanges: const ['Last 7 days', 'Last 30 days', 'Last 90 days'],
      onTimeRangeChanged: (String newRange) {
        setState(() {
          _selectedTimeRange = newRange;
        });
        _fetchAnalyticsData();
      },
    );
  }

  List<FlSpot> _generateSpots(String key) {
    final dailyPoints = _analyticsData['daily_points'] as List<dynamic>? ?? [];
    return dailyPoints.asMap().entries.map((entry) {
      final index = entry.key;
      final point = entry.value as Map<String, dynamic>;
      return FlSpot(index.toDouble(), (point[key] ?? 0).toDouble());
    }).toList();
  }
}
