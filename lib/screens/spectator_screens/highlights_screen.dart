import 'package:flutter/material.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/screens/spectator_screens/watch_vision_screen.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:provider/provider.dart';

class HighlightsScreen extends StatefulWidget {
  const HighlightsScreen({super.key});

  @override
  _HighlightsScreenState createState() => _HighlightsScreenState();
}

class _HighlightsScreenState extends State<HighlightsScreen> {
  List<Vision> _highlights = [];
  bool _isLoading = true;
  late APIIntegrationService apiService;

  @override
  void initState() {
    super.initState();
    apiService = Provider.of<APIIntegrationService>(context, listen: false);
    _fetchRecommendedVisions();
  }

  Future<void> _fetchRecommendedVisions() async {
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
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_highlights.isEmpty) {
      return const Center(child: Text('No highlights available'));
    }

    return WatchVisionScreen(
      visions: _highlights,
      enableRecommendations: true,
      enableChat: false,
    );
  }
}
