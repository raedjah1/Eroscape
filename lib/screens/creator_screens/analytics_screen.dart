import 'dart:math';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/widgets/analytics/analytics_chart_card.dart.dart';
import 'package:pov/widgets/analytics/dashboard_analytics_card.dart';

class AnalyticsScreen extends StatefulWidget {
  @override
  _AnalyticsScreenState createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Analytics',
          style:
              TextStyle(color: Colors.white, fontFamily: AppFonts.gilroyBold),
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            const Tab(text: 'Overview'),
            const Tab(text: 'Audience'),
          ],
          indicatorColor: const Color(0xFF9CCC65),
          labelColor: const Color(0xFF9CCC65),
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
              itemCount: 7,
              onPageChanged: (int page) {
                setState(() {
                  _currentPage = page;
                });
              },
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: AnalyticsChartCard(
                    title: 'Total Subscriptions',
                    spots: _generateRandomSpots(),
                    timeRanges: ['Last 30 days', 'Last 7 days', 'Today'],
                    onTimeRangeChanged: (String newRange) {
                      // Handle time range change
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
        7,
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
            _buildInsightCard('Age', [
              ['7 - 13 years old', '10%'],
              ['13 - 18 years old', '54.4%'],
              ['25 - 35 years old', '35%'],
            ]),
            const SizedBox(height: 16),
            _buildInsightCard('Gender', [
              ['Male', '40%'],
              ['Female', '54.4%'],
              ['Other', '5.6%'],
            ]),
            const SizedBox(height: 16),
            _buildInsightCard('Geographics', [
              ['United States', '30%'],
              ['United Kingdom', '54.4%'],
              ['Brazil', '15.6%'],
            ]),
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
        _buildPOVItem('The Search for SpongeBob', '8.5K views'),
        _buildPOVItem('The Search for SpongeBob', '7.2K views'),
      ],
    );
  }

  Widget _buildPOVItem(String title, String views) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Container(
            width: 100,
            height: 60,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              image: const DecorationImage(
                image: AssetImage('assets/images/spongebob_thumbnail.jpg'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                      color: Colors.white, fontFamily: AppFonts.gilroyMedium),
                ),
                Text(
                  views,
                  style: const TextStyle(
                      color: Colors.grey, fontFamily: AppFonts.gilroyRegular),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightCard(String title, List<List<String>> data) {
    return DashboardAnalyticsCard(
      items: data
          .map((item) => DashboardAnalyticsItem(
                label: item[0],
                value: item[1],
              ))
          .toList(),
      timeRanges: ['Last 7 days', 'Last 30 days', 'Last 90 days'],
      onTimeRangeChanged: (String newRange) {
        // TODO: Implement time range change functionality
      },
    );
  }

  List<FlSpot> _generateRandomSpots() {
    final random = Random();
    return List.generate(30, (index) {
      return FlSpot(index.toDouble(), 30000 + random.nextInt(30000).toDouble());
    });
  }
}
