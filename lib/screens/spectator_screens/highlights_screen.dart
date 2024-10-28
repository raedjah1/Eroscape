import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/screens/spectator_screens/watch_vision_screen.dart';

class HighlightsScreen extends StatefulWidget {
  @override
  _HighlightsScreenState createState() => _HighlightsScreenState();
}

class _HighlightsScreenState extends State<HighlightsScreen> {
  late List<Vision> _highlights;
  final PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();
    _highlights = _generatePlaceholderVisions();
  }

  List<Vision> _generatePlaceholderVisions() {
    // Use more reliable sample videos
    final List<String> sampleVideos = [
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4',
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ElephantsDream.mp4',
    ];

    // For testing, start with standard format only
    final List<Map<String, String>> vrFormats = [
      {'aspectRatio': 'Standard', 'stereoMapping': ''},
      {'aspectRatio': 'Standard', 'stereoMapping': ''},
      {'aspectRatio': 'Standard', 'stereoMapping': ''},
      // Add VR formats back once standard playback is working
      // {'aspectRatio': 'VR180', 'stereoMapping': 'Side By Side'},
      // {'aspectRatio': 'VR360', 'stereoMapping': 'Top Bottom'},
    ];

    return List.generate(
      15,
      (index) {
        final vrFormat = vrFormats[index % vrFormats.length];
        return Vision(
          pk: index,
          title: 'Highlight Vision #${index + 1}',
          thumbnail: 'https://picsum.photos/seed/$index/1080/1920',
          description: 'This is an amazing highlight vision #${index + 1}',
          views: 1000 + (index * 100),
          url: sampleVideos[index % sampleVideos.length],
          creator: Creator(
            pk: index,
            username: 'creator$index',
            subscriptionPrice: 4.99,
            subscribers: 1000 + (index * 100),
            profilePicUrl: 'https://i.pravatar.cc/150?img=$index',
            coverPicUrl: 'https://picsum.photos/seed/$index/1080/360',
            bio: 'Creator bio for creator$index',
            isVerified: index % 3 == 0,
          ),
          likes: 500 + (index * 50),
          interests: ['VR', 'Gaming', 'Tech'],
          live: false,
          aspectRatio: vrFormat['aspectRatio'],
          createdAt: DateTime.now().subtract(Duration(days: index)),
          stereoMapping: vrFormat['stereoMapping'],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return WatchVisionScreen(
      visions: _highlights,
      enableRecommendations: true,
      enableChat: false, // Explicitly disable chat for highlights
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }
}
