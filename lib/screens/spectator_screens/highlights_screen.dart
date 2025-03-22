import 'package:flutter/material.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/screens/spectator_screens/watch_vision_screen.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:provider/provider.dart';
import 'package:pov/utils/app_state.dart';
import 'package:pov/widgets/visions/ShimmerHighlightScreen.dart';
import 'package:pov/widgets/network/NetworkErrorWidget.dart';
import 'package:pov/utils/app_strings.dart';

class HighlightsScreen extends StatefulWidget {
  const HighlightsScreen({super.key});

  @override
  _HighlightsScreenState createState() => _HighlightsScreenState();
}

class _HighlightsScreenState extends State<HighlightsScreen> with AutomaticKeepAliveClientMixin {
  List<Vision> _highlights = [];
  bool _isLoading = true;
  late APIIntegrationService apiService;
  bool _isActive = false;
  bool _hasNetworkError = false;
  String _errorMessage = '';

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    apiService = Provider.of<APIIntegrationService>(context, listen: false);
    AppState.isHighlightsActive.addListener(_handleHighlightsActiveChange);
    _isActive = AppState.isHighlightsActive.value;
    _initializeHighlights();
  }

  void _handleHighlightsActiveChange() {
    final bool isActive = AppState.isHighlightsActive.value;
    if (isActive != _isActive) {
      setState(() {
        _isActive = isActive;
      });
      
      // If we're becoming active and we have an error, try refreshing
      if (isActive && _hasNetworkError) {
        _refreshHighlights();
      }
    }
  }

  Future<void> _initializeHighlights() async {
    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
      _hasNetworkError = false;
    });
    
    try {
      final response = await apiService.visionService.getRecommendedVisions(
        page: 1,
      );

      if (!mounted) return;

      if (response.containsKey('error') && response['error'] == true) {
        // Check if this is a network error
        final errorMsg = response['message'].toString().toLowerCase();
        final isNetworkError = errorMsg.contains('network') || 
                              errorMsg.contains('socket') ||
                              errorMsg.contains('connection') ||
                              errorMsg.contains('host lookup') ||
                              errorMsg.contains('dns');
        
        setState(() {
          _isLoading = false;
          _hasNetworkError = true;
          _errorMessage = isNetworkError 
              ? 'Network error. Please check your connection and try again.'
              : 'Failed to load visions. Please try again later.';
        });
        return;
      }

      if (!response.containsKey('results')) {
        throw Exception('Invalid response format or empty response.');
      }

      final List<dynamic> results = response['results'];

      setState(() {
        _highlights = results.map((data) => Vision.fromJson(data)).toList();
        _isLoading = false;
        _hasNetworkError = false;
      });
    } catch (error) {
      print('Error fetching recommended visions: $error');
      
      if (!mounted) return;
      
      // Check if this is a network error
      final errorString = error.toString().toLowerCase();
      final isNetworkError = errorString.contains('network error') || 
                            errorString.contains('socket') ||
                            errorString.contains('connection') ||
                            errorString.contains('host lookup') ||
                            errorString.contains('dns');
      
      setState(() {
        _isLoading = false;
        _hasNetworkError = true;
        _errorMessage = isNetworkError 
            ? 'Network error. Please check your connection and try again.'
            : 'Failed to load visions. Please try again later.';
      });
      
      // Set up automatic retry after 30 seconds if it's a network error
      if (isNetworkError) {
        Future.delayed(const Duration(seconds: 30), () {
          if (mounted && _hasNetworkError && _isActive) {
            print('Auto-retrying highlights fetch after network error');
            _refreshHighlights();
          }
        });
      }
    }
  }

  Future<void> _refreshHighlights() async {
    _initializeHighlights();
  }

  @override
  void dispose() {
    AppState.isHighlightsActive.removeListener(_handleHighlightsActiveChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (!_isActive) {
      return const SizedBox.shrink();
    }

    // Show network error widget center stage when there's a connection issue
    if (_hasNetworkError) {
      return Center(
        child: NetworkErrorWidget(
          onRetry: _refreshHighlights,
          message: _errorMessage,
          title: 'Connection Error',
          icon: Icons.signal_wifi_off,
        ),
      );
    }

    if (_isLoading) {
      return const ShimmerHighlightScreen();
    }

    if (_highlights.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.videocam_off,
                size: 64,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
              ),
              const SizedBox(height: 16),
              Text(
                'No highlights available',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Check back later for new content',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return WatchVisionScreen(
      visions: _highlights,
      enableChat: false,
      showControls: false,
      isActive: _isActive,
      initialIndex: 0,
    );
  }
}
