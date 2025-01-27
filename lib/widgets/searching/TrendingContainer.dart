import 'package:flutter/material.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/widgets/visions/VisionCard.dart';
import 'package:pov/widgets/visions/ShimmerVisionCard.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:provider/provider.dart';

class TrendingContainer extends StatefulWidget {
  final String? selectedInterest;
  final Function(Vision)? onVisionSelected;

  const TrendingContainer({
    super.key,
    this.selectedInterest,
    this.onVisionSelected,
  });

  @override
  _TrendingContainerState createState() => _TrendingContainerState();
}

class _TrendingContainerState extends State<TrendingContainer> {
  List<Vision> _trendingVisions = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasError = false;
  int _currentPage = 1;
  final ScrollController _scrollController = ScrollController();
  late APIIntegrationService apiService;
  bool _hasReachedEnd = false;

  @override
  void initState() {
    super.initState();
    apiService = Provider.of<APIIntegrationService>(context, listen: false);
    _setupScrollController();
    _fetchTrendingVisions();
  }

  void _setupScrollController() {
    _scrollController.addListener(() {
      if (!_debounce &&
          _scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 200) {
        _onScroll();
      }
    });
  }

  bool _debounce = false;
  void _onScroll() async {
    if (_isLoadingMore || _hasReachedEnd) return;

    _debounce = true;
    await _fetchTrendingVisions();
    await Future.delayed(const Duration(milliseconds: 500));
    _debounce = false;
  }

  Future<void> _onRefresh() async {
    setState(() {
      _currentPage = 1;
      _hasReachedEnd = false;
      _hasError = false;
    });
    await _fetchTrendingVisions();
  }

  Future<void> _fetchTrendingVisions() async {
    if (_isLoadingMore) return;

    setState(() {
      _isLoadingMore = true;
      if (_currentPage == 1) _isLoading = true;
    });

    try {
      final response = await apiService.visionService.getTrendingVisions(
        page: _currentPage,
        interest: widget.selectedInterest,
      );

      if (!response.containsKey('results')) {
        throw Exception('Invalid response format');
      }

      final List<dynamic> results = response['results'];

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

          if (results.isEmpty) {
            _hasReachedEnd = true;
          } else {
            _currentPage++;
          }

          _isLoading = false;
          _isLoadingMore = false;
          _hasError = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
          _hasError = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to load trending visions'),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: _onRefresh,
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.onSurface.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Icon(
                    Icons.trending_up,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Trending Visions',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(16),
                child: ShimmerVisionCard(),
              )
            else if (_hasError && _trendingVisions.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Text('Failed to load visions'),
                      ElevatedButton(
                        onPressed: _onRefresh,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            else if (_trendingVisions.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No trending visions found'),
                ),
              )
            else
              ListView.builder(
                controller: _scrollController,
                shrinkWrap: true,
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: _trendingVisions.length + (_isLoadingMore ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _trendingVisions.length) {
                    if (_hasReachedEnd) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(
                          child: Text('No more visions to load'),
                        ),
                      );
                    }
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: ShimmerVisionCard(),
                    );
                  }

                  return Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: VisionCard(
                      vision: _trendingVisions[index],
                      onPressed: () {
                        final selectedVision = _trendingVisions[index];
                        setState(() {
                          _trendingVisions.removeAt(index);
                          _trendingVisions.insert(0, selectedVision);
                        });
                        widget.onVisionSelected?.call(selectedVision);
                      },
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }
}
