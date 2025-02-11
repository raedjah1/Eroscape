import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:pov/widgets/analytics/analytics_chart_card.dart.dart';
import 'package:pov/widgets/analytics/dashboard_analytics_card.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/widgets/creator/creator_vision_card.dart';
import 'package:pov/widgets/analytics/shimmer_analytics_card.dart';
import 'package:pov/widgets/analytics/shimmer_audience_card.dart';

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
  bool _isLoading = false;
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    _initializeData();
  }

  void _initializeData() {
    _fetchAnalyticsData();
    _loadVisions();
  }

  Future<void> _onRefresh() async {
    setState(() {
      _visionsCurrentPage = 1;
      _analyticsData = {}; // Clear all data
      _isLoading = true;
    });
    
    try {
      await Future.wait([
        _fetchAnalyticsData(),
        _loadVisions(),
      ]);
    } catch (e) {
      print('Error during refresh: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels ==
        _scrollController.position.maxScrollExtent) {
      _loadVisions();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchAnalyticsData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final profileProvider =
          Provider.of<ProfileProvider>(context, listen: false);

      int timeSpan = 30;
      switch (_selectedTimeRange) {
        case 'Last year':
          timeSpan = 365;
          break;
        case 'Last 7 days':
          timeSpan = 7;
          break;
        case 'Today':
          timeSpan = 1;
          break;
      }

      final overview =
          await profileProvider.getAnalyticsOverview(timeSpan: timeSpan);
      final detailed =
          await profileProvider.getAnalyticsDetailed(timeSpan: timeSpan);
      final audience =
          await profileProvider.getAnalyticsAudience(timeSpan: timeSpan);

      print('Overview data: $overview');
      print('Detailed data: $detailed');
      print('Audience data: $audience');

      setState(() {
        _analyticsData = {
          ...overview,
          'detailed_daily_points': detailed,
          'audience_daily_points': audience,
        };
      });

      print('Final analytics data: $_analyticsData');
    } catch (e, stackTrace) {
      print('Error fetching analytics data: $e');
      print('Stack trace: $stackTrace');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<List<Vision>?> _loadVisions() async {
    if (_isLoading && _visionsCurrentPage > 1) return null;

    setState(() {
      if (_visionsCurrentPage == 1) {
        _isLoading = true;
      }
    });

    try {
      final visionProvider = context.read<VisionProvider>();
      final profileProvider = context.read<ProfileProvider>();
      final creatorId = profileProvider.creator?.pk;
      
      if (creatorId != null) {
        final visions = await visionProvider.getVisionsByCreator(
          creatorId,
          page: _visionsCurrentPage,
        );
        
        if (mounted) {
          setState(() {
            if (_visionsCurrentPage == 1) {
              // Clear existing visions if this is the first page
              _analyticsData['top_visions'] = visions;
            } else {
              // Append to existing visions
              final existingVisions = _analyticsData['top_visions'] as List<Vision>? ?? [];
              _analyticsData['top_visions'] = [...existingVisions, ...visions];
            }
          });
        }
        
        _visionsCurrentPage++;
        return visions;
      }
    } catch (e) {
      print('Error loading visions: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(
              text: 'Overview',
              height: 64,
            ),
            Tab(
              text: 'Audience',
              height: 64,
            ),
          ],
          indicatorColor: theme.colorScheme.primary,
          labelColor: theme.colorScheme.primary,
          unselectedLabelColor: theme.colorScheme.onSurface,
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
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: SingleChildScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'Summary',
                style: theme.textTheme.titleLarge,
              ),
            ),
            if (_analyticsData.isEmpty || _isLoading)
              const SizedBox(
                height: 356,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.0),
                  child: ShimmerAnalyticsCard(),
                ),
              )
            else if (_analyticsData['detailed_daily_points'] == null ||
                (_analyticsData['detailed_daily_points'] is List &&
                    _analyticsData['detailed_daily_points'].isEmpty))
              SizedBox(
                height: 356,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Card(
                    color: theme.colorScheme.surface,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    child: Center(
                      child: Text(
                        'No data available',
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                  ),
                ),
              )
            else
              SizedBox(
                height: 356,
                child: PageView.builder(
                  itemCount: 8,
                  onPageChanged: (int page) {
                    setState(() {
                      _currentPage = page;
                    });
                  },
                  itemBuilder: (context, index) {
                    List<String> titles = [
                      'Total Views',
                      'Total Subscribers',
                      'New Subscribers',
                      'Churned Subscribers',
                      'Total Likes',
                      'Total Comments',
                      'Unique Engagers',
                      'Likes Per Video',
                    ];
                    List<String> keys = [
                      'total_views',
                      'total_subscribers',
                      'new_subscribers',
                      'churned_subscribers',
                      'total_likes',
                      'total_comments',
                      'unique_engagers',
                      'likes_per_video',
                    ];

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: AnalyticsChartCard(
                        title: titles[index],
                        spots: _generateSpots(keys[index]),
                        timeRanges: const [
                          'Last year',
                          'Last 30 days',
                          'Last 7 days',
                          'Today'
                        ],
                        selectedTimeRange: _selectedTimeRange,
                        onTimeRangeChanged: (String newRange) {
                          setState(() {
                            _selectedTimeRange = newRange;
                            _analyticsData = {}; // Clear data when time range changes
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
      ),
    );
  }

  Widget _buildPageIndicator() {
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        8,
        (index) => Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _currentPage == index
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurface.withOpacity(0.5),
          ),
        ),
      ),
    );
  }

  Widget _buildAudienceTab() {
    final theme = Theme.of(context);

    if (_analyticsData.isEmpty || _isLoading) {
      return RefreshIndicator(
        onRefresh: _onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Insights',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                ...List.generate(
                    3,
                    (index) => const Padding(
                          padding: EdgeInsets.only(bottom: 16.0),
                          child: ShimmerAudienceCard(),
                        )),
                // Add extra space to ensure pull refresh works
                const SizedBox(height: 100),
              ],
            ),
          ),
        ),
      );
    }

    // Extract the demographic data
    final Map<String, dynamic> ageData = _analyticsData['age_breakdown'] ?? {};
    final Map<String, dynamic> genderData =
        _analyticsData['gender_breakdown'] ?? {};
    final Map<String, dynamic> geoData = _analyticsData['top_countries'] ?? {};

    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Insights',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              _buildInsightCard('Age Distribution', ageData),
              const SizedBox(height: 16),
              _buildInsightCard('Gender Distribution', genderData),
              const SizedBox(height: 16),
              _buildInsightCard('Geographic Distribution', geoData),
              // Add extra space to ensure pull refresh works
              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInsightCard(String title, Map<String, dynamic> data) {
    if (_isLoading) {
      return const ShimmerAudienceCard();
    }

    final List<DashboardAnalyticsItem> items = data.isEmpty
        ? [
            const DashboardAnalyticsItem(
              label: 'No data available',
              value: '-',
            ),
          ]
        : data.entries
            .map((entry) => DashboardAnalyticsItem(
                  label: entry.key,
                  value: '${entry.value}%',
                ))
            .toList();

    return DashboardAnalyticsCard(
      title: title,
      items: items,
      timeRanges: const ['Last year', 'Last 30 days', 'Last 7 days', 'Today'],
      selectedTimeRange: _selectedTimeRange,
      onTimeRangeChanged: (String newRange) {
        setState(() {
          _selectedTimeRange = newRange;
          _isLoading = true;
        });
        _fetchAnalyticsData();
      },
    );
  }

  Widget _buildTopPOVs() {
    final theme = Theme.of(context);
    final visions = _analyticsData['top_visions'] as List<Vision>? ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Top POVs',
              style: theme.textTheme.titleLarge,
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_isLoading && _visionsCurrentPage == 1)
          Column(
            children: List.generate(
              2,
              (index) => const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0),
                child: ShimmerAnalyticsCard(),
              ),
            ),
          )
        else if (visions.isEmpty)
          Padding(
            padding: const EdgeInsets.all(36.0),
            child: Center(
              child: Column(
                children: [
                  Icon(
                    Icons.video_library_outlined,
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                    size: 48,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No POVs available',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Start creating POVs to see your top performing content',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          Column(
            children: visions
                .take(5)
                .map((vision) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: CreatorVisionCard(
                        vision: vision,
                      ),
                    ))
                .toList(),
          ),
      ],
    );
  }

  List<FlSpot> _generateSpots(String key) {
    List<dynamic> dailyPoints = [];

    // Get the daily points from the correct source based on metric type
    var points = _getDataSourceForMetric(key);
    print('Raw points data for $key: $points');
    
    if (points is List) {
      dailyPoints = points;
    } else if (points is Map) {
      // Handle nested data structure
      if (points.containsKey('audience_daily_points')) {
        dailyPoints = List.from(points['audience_daily_points']);
      } else if (points.containsKey('detailed_daily_points')) {
        dailyPoints = List.from(points['detailed_daily_points']);
      } else {
        dailyPoints = [points];
      }
    }

    if (dailyPoints.isEmpty) {
      print('No daily points found for $key');
      return [];
    }

    print('Number of daily points before processing: ${dailyPoints.length}');
    print('First daily point sample: ${dailyPoints.first}');

    // Sort daily points by date first
    dailyPoints.sort((a, b) {
      final dateA = DateTime.parse(a['date'].toString());
      final dateB = DateTime.parse(b['date'].toString());
      return dateA.compareTo(dateB);
    });

    final spots = dailyPoints
        .map((point) {
          if (point == null) {
            print('Skipping null point');
            return null;
          }

          // Safely parse the date
          DateTime date;
          try {
            final dateStr = point['date']?.toString();
            if (dateStr == null) {
              print('No date found in point: $point');
              return null;
            }
            date = DateTime.parse(dateStr);
          } catch (e) {
            print('Error parsing date: $e for point: $point');
            return null;
          }

          // Convert to milliseconds since epoch for FlSpot x value
          final xValue = date.millisecondsSinceEpoch.toDouble();

          // Safely convert value to double
          double value = 0.0;
          try {
            dynamic rawValue;
            
            // Handle different keys and their locations
            switch (key) {
              case 'total_views':
                rawValue = point['views'] ?? 0;
                break;
              case 'total_subscribers':
                rawValue = point['total_subscribers'] ?? 0;
                break;
              case 'total_likes':
                rawValue = point['total_likes'] ?? 0;
                break;
              case 'total_comments':
                rawValue = point['total_comments'] ?? 0;
                break;
              case 'unique_engagers':
                rawValue = point['unique_engagers'] ?? 0;
                print('Unique engagers value for ${point['date']}: $rawValue');
                break;
              case 'likes_per_video':
                rawValue = point['likes_per_video'] ?? 0;
                break;
            }
            
            print('Raw value for $key: $rawValue');
            
            if (rawValue != null) {
              if (rawValue is num) {
                value = rawValue.toDouble();
              } else if (rawValue is String) {
                value = double.tryParse(rawValue) ?? 0.0;
              }
            }

          } catch (e) {
            print('Error parsing value for $key: $e for point: $point');
            return null;
          }

          print('Generated spot for $key: date=$date, value=$value');
          return FlSpot(xValue, value);
        })
        .where((spot) => spot != null)
        .cast<FlSpot>()
        .toList();

    print('Number of final spots for $key: ${spots.length}');
    print('Final spots for $key: $spots');
    return spots;
  }

  dynamic _getDataSourceForMetric(String key) {
    // Determine which data source to use based on the metric
    switch (key) {
      case 'total_subscribers':
      case 'total_likes':
      case 'total_comments':
      case 'unique_engagers':
      case 'likes_per_video':
        return _analyticsData['audience_daily_points'];
      case 'total_views':
        return _analyticsData['detailed_daily_points'];
      default:
        return _analyticsData['detailed_daily_points'];
    }
  }
}
