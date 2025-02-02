import 'package:flutter/material.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/screens/spectator_screens/watch_vision_screen.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:provider/provider.dart';
import 'package:pov/utils/app_state.dart';
import 'package:pov/widgets/visions/ShimmerHighlightScreen.dart';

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
    }
  }

  Future<void> _initializeHighlights() async {
    if (!mounted) return;
    
    try {
      final response = await apiService.visionService.getRecommendedVisions(
        page: 1,
      );

      if (!response.containsKey('results')) {
        throw Exception('Invalid response format or empty response.');
      }

      final List<dynamic> results = response['results'];

      if (mounted) {
        setState(() {
          _highlights = results.map((data) => Vision.fromJson(data)).toList();
          _isLoading = false;
        });
      }
    } catch (error) {
      print('Error fetching recommended visions: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to load visions. Please try again.'),
          ),
        );
      }
    }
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

    if (_isLoading) {
      return const ShimmerHighlightScreen();
    }

    if (_highlights.isEmpty) {
      return const Center(child: Text('No highlights available'));
    }

    return WatchVisionScreen(
      visions: _highlights,
      enableRecommendations: true,
      enableChat: false,
      isActive: _isActive,
      showCloseButton: false,
      showControls: false,
    );
  }
}
