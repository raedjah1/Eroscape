import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/widgets/visions/VisionCard.dart';
import 'package:pov/widgets/visions/ShimmerVisionCard.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/screens/spectator_screens/watch_vision_screen.dart';

class PPVCollectionScreen extends StatefulWidget {
  const PPVCollectionScreen({super.key});

  @override
  _PPVCollectionScreenState createState() => _PPVCollectionScreenState();
}

class _PPVCollectionScreenState extends State<PPVCollectionScreen> {
  final ScrollController _scrollController = ScrollController();
  int _currentPage = 1;
  bool _isLoadingMore = false;
  bool _hasMorePages = true;
  bool _hasError = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final visionProvider = Provider.of<VisionProvider>(context, listen: false);
    
    try {
      final visions = await visionProvider.fetchPPVVisions();
      
      if (mounted) {
        setState(() {
          _hasError = false;
          _errorMessage = null;
          _hasMorePages = visions.length >= 10; // Assuming page size is 10
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasError = true;
          _errorMessage = 'Failed to load PPV visions. Please try again.';
        });
        
        // Show error in snackbar
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(visionProvider.errorMessage ?? 'An error occurred'),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Dismiss',
              textColor: Colors.white,
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
              },
            ),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent * 0.8 &&
        !_isLoadingMore &&
        _hasMorePages &&
        !_hasError) {
      _loadMoreVisions();
    }
  }

  Future<void> _loadMoreVisions() async {
    if (_isLoadingMore) return;

    setState(() {
      _isLoadingMore = true;
    });

    try {
      final visionProvider = Provider.of<VisionProvider>(context, listen: false);
      final nextPage = _currentPage + 1;
      final visions = await visionProvider.fetchPPVVisions(page: nextPage);

      if (mounted) {
        setState(() {
          _currentPage = nextPage;
          _hasMorePages = visions.length >= 10; // Assuming page size is 10
          _hasError = false;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        final visionProvider = Provider.of<VisionProvider>(context, listen: false);
        setState(() {
          _hasError = true;
          _errorMessage = 'Failed to load more visions. Please try again.';
        });
        
        // Show error in snackbar
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(visionProvider.errorMessage ?? 'An error occurred'),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Dismiss',
              textColor: Colors.white,
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
              },
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
        });
      }
    }
  }

  Future<void> _refreshVisions() async {
    setState(() {
      _currentPage = 1;
      _hasMorePages = true;
      _hasError = false;
      _errorMessage = null;
    });

    try {
      final visionProvider = Provider.of<VisionProvider>(context, listen: false);
      await visionProvider.fetchPPVVisions();
    } catch (e) {
      if (mounted) {
        final visionProvider = Provider.of<VisionProvider>(context, listen: false);
        setState(() {
          _hasError = true;
          _errorMessage = 'Failed to refresh visions. Please try again.';
        });
        
        // Show error in snackbar
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(visionProvider.errorMessage ?? 'An error occurred'),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Dismiss',
              textColor: Colors.white,
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
              },
            ),
          ),
        );
      }
    }
  }

  Widget _buildErrorView(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: theme.colorScheme.error,
          ),
          const SizedBox(height: 16),
          Text(
            _errorMessage ?? 'An error occurred',
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontFamily: AppFonts.gilroyBold,
              fontSize: 18,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _refreshVisions,
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyView(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.video_library,
            size: 64,
            color: theme.colorScheme.onSurface.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'No purchased visions yet',
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontFamily: AppFonts.gilroyBold,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Visions you purchase will appear here',
            style: TextStyle(
              color: theme.colorScheme.onSurface.withOpacity(0.7),
              fontFamily: AppFonts.gilroyMedium,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingView() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 5, // Show 5 shimmer cards while loading
      itemBuilder: (context, index) {
        return const Padding(
          padding: EdgeInsets.only(bottom: 16.0),
          child: ShimmerVisionCard(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'PPV Collection',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontFamily: AppFonts.gilroyBold,
            fontSize: 20,
          ),
        ),
      ),
      body: Consumer<VisionProvider>(
        builder: (context, visionProvider, child) {
          // Show shimmer loading state when loading initial data
          if (visionProvider.isLoading) {
            return _buildLoadingView();
          }

          if (_hasError) {
            return _buildErrorView(theme);
          }

          final ppvVisions = visionProvider.getPPVVisionsByPage(_currentPage);
          
          if (ppvVisions.isEmpty && !_isLoadingMore) {
            return _buildEmptyView(theme);
          }

          return RefreshIndicator(
            onRefresh: _refreshVisions,
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: ppvVisions.length + (_isLoadingMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == ppvVisions.length) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: CircularProgressIndicator(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  );
                }

                final vision = ppvVisions[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: VisionCard(
                    vision: vision,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => WatchVisionScreen(
                            visions: [vision],
                            enableRecommendations: false,
                            isTesting: false,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
