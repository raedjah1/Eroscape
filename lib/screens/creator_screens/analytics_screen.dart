import 'package:flutter/material.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/widgets/analytics/analytics_chart_card.dart.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/widgets/analytics/dashboard_analytics_card.dart';
import 'package:pov/widgets/visions/VisionCard.dart';

class AnalyticsScreen extends StatefulWidget {
  @override
  _AnalyticsScreenState createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildOverviewTab(),
                  _buildAudienceTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Analytics',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontFamily: AppFonts.gilroyBold,
            ),
          ),
          const SizedBox(height: 16),
          TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'Overview'),
              Tab(text: 'Audience'),
            ],
            indicatorColor: const Color(0xFF9CCC65),
            labelColor: const Color(0xFF9CCC65),
            unselectedLabelColor: Colors.grey,
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Summary',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontFamily: AppFonts.gilroyBold,
              ),
            ),
            const SizedBox(height: 16),
            AnalyticsChartCard(
              title: 'Views',
              timeRanges: const ['Last 30 days', 'Last 7 days', 'Today'],
              onTimeRangeChanged: (String newRange) {
                // Handle time range change
              },
              spots: [
                // Add your data points here
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                        color: const Color(0xFF9CCC65),
                        shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                        color: Colors.grey, shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                        color: Colors.grey, shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                        color: Colors.grey, shape: BoxShape.circle)),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Top POVs',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontFamily: AppFonts.gilroyBold,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    // Handle See more button tap
                  },
                  child: Text(
                    'See more',
                    style: TextStyle(
                        color: const Color(0xFF9CCC65),
                        fontFamily: AppFonts.gilroyMedium),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // VisionCard(
            //   vision: Vision(
            //     title: 'The Search for SpongeBob',
            //     views: 798000,
            //     timeAgo: 'Last week',
            //     thumbnail: 'assets/images/spongebob_search.jpg',
            //     moneyEarned: 95.00,
            //     likes: 125,
            //     comments: 879,
            //   ),
            //   onPressed: () {
            //     // Handle vision card tap
            //   },
            // ),
            // const SizedBox(height: 16),
            // VisionCard(
            //   vision: Vision(
            //     title: 'The Search for SpongeBob',
            //     views: 798000,
            //     timeAgo: 'Last week',
            //     thumbnail: 'assets/images/spongebob_search.jpg',
            //     moneyEarned: 95.00,
            //     likes: 125,
            //     comments: 879,
            //   ),
            //   onPressed: () {
            //     // Handle vision card tap
            //   },
            // ),
          ],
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
            Text(
              'Summary',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontFamily: AppFonts.gilroyBold,
              ),
            ),
            const SizedBox(height: 16),
            AnalyticsChartCard(
              title: 'Total Subscriptions',
              timeRanges: const ['Last 30 days', 'Last 7 days', 'Today'],
              onTimeRangeChanged: (String newRange) {
                // Handle time range change
              },
              spots: [
                // Add your data points here
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                  6,
                  (index) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                                color: index == 0
                                    ? const Color(0xFF9CCC65)
                                    : Colors.grey,
                                shape: BoxShape.circle)),
                      )),
            ),
            const SizedBox(height: 24),
            Text(
              'Insights',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontFamily: AppFonts.gilroyBold,
              ),
            ),
            const SizedBox(height: 16),
            DashboardAnalyticsCard(
              items: [
                DashboardAnalyticsItem(label: '7 - 13 years old', value: '10%'),
                DashboardAnalyticsItem(
                    label: '13 - 18 years old', value: '56%'),
                DashboardAnalyticsItem(
                    label: '25 - 35 years old', value: '70%'),
              ],
              timeRanges: const ['Last 30 days', 'Last 7 days', 'Today'],
              onTimeRangeChanged: (String newRange) {
                // Handle time range change
              },
            ),
            const SizedBox(height: 16),
            DashboardAnalyticsCard(
              items: [
                DashboardAnalyticsItem(label: 'Male', value: '10%'),
                DashboardAnalyticsItem(label: 'Female', value: '56%'),
                DashboardAnalyticsItem(label: 'Other', value: '70%'),
              ],
              timeRanges: const ['Last 30 days', 'Last 7 days', 'Today'],
              onTimeRangeChanged: (String newRange) {
                // Handle time range change
              },
            ),
            const SizedBox(height: 16),
            DashboardAnalyticsCard(
              items: [
                DashboardAnalyticsItem(label: 'United States', value: '10%'),
                DashboardAnalyticsItem(label: 'United Kingdom', value: '56%'),
                DashboardAnalyticsItem(label: 'Brazil', value: '70%'),
              ],
              timeRanges: const ['Last 30 days', 'Last 7 days', 'Today'],
              onTimeRangeChanged: (String newRange) {
                // Handle time range change
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}
