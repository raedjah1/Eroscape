import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/widgets/visions/VisionCard.dart';

class WatchHistoryScreen extends StatefulWidget {
  @override
  _WatchHistoryScreenState createState() => _WatchHistoryScreenState();
}

class _WatchHistoryScreenState extends State<WatchHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ProfileProvider>(context, listen: false).loadWatchHistory();
    });
  }

  void _removeFromHistory(Vision vision) {
    Provider.of<ProfileProvider>(context, listen: false).removeFromWatchHistory(vision.pk).then((success) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Removed from watch history')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to remove from watch history')),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Watch History'),
        actions: [
          IconButton(
            icon: Icon(Icons.delete_outline),
            onPressed: () {
              // Implement clear all history functionality
            },
          ),
        ],
      ),
      body: Consumer<ProfileProvider>(
        builder: (context, profileProvider, child) {
          if (profileProvider.isLoading) {
            return Center(child: CircularProgressIndicator());
          }

          var watchHistory = profileProvider.watchHistory;
          var groupedHistory = _groupWatchHistory(watchHistory);

          return ListView(
            padding: EdgeInsets.all(16),
            children: [
              if (groupedHistory['Today']?.isNotEmpty ?? false)
                _buildSection('Today', groupedHistory['Today']!),
              if (groupedHistory['Yesterday']?.isNotEmpty ?? false)
                _buildSection('Yesterday', groupedHistory['Yesterday']!),
              // Add more sections as needed
            ],
          );
        },
      ),
    );
  }

  Widget _buildSection(String title, List<Vision> visions) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        ...visions.map((vision) => Padding(
          padding: const EdgeInsets.only(bottom: 16.0),
          child: Dismissible(
            key: Key(vision.pk.toString()),
            direction: DismissDirection.endToStart,
            onDismissed: (direction) {
              _removeFromHistory(vision);
            },
            background: Container(
              alignment: Alignment.centerRight,
              padding: EdgeInsets.only(right: 20.0),
              color: Colors.red,
              child: Icon(Icons.delete, color: Colors.white),
            ),
            child: VisionCard(
              vision: vision,
              onPressed: () {
                // Implement navigation to vision details
              },
            ),
          ),
        )).toList(),
      ],
    );
  }

  Map<String, List<Vision>> _groupWatchHistory(List<Vision> watchHistory) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(Duration(days: 1));

    return {
      'Today': watchHistory.where((vision) => 
        vision.createdAt.isAfter(today)).toList(),
      'Yesterday': watchHistory.where((vision) => 
        vision.createdAt.isAfter(yesterday) && vision.createdAt.isBefore(today)).toList(),
      'Older': watchHistory.where((vision) => 
        vision.createdAt.isBefore(yesterday)).toList(),
    };
  }
}

