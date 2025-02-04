import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/widgets/visions/VisionCard.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/screens/spectator_screens/watch_vision_screen.dart';

class WatchHistoryScreen extends StatefulWidget {
  const WatchHistoryScreen({super.key});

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
    Provider.of<ProfileProvider>(context, listen: false)
        .removeFromWatchHistory(vision.pk)
        .then((success) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Removed from watch history',
              style: TextStyle(
                fontFamily: AppFonts.gilroyMedium,
              ),
            ),
            backgroundColor: Theme.of(context).colorScheme.secondary,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to remove from watch history',
              style: TextStyle(
                fontFamily: AppFonts.gilroyMedium,
              ),
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    });
  }

  void _clearAllHistory() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        final theme = Theme.of(context);
        return AlertDialog(
          backgroundColor: theme.colorScheme.surface,
          title: Text(
            'Clear Watch History',
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontFamily: AppFonts.gilroyBold,
            ),
          ),
          content: Text(
            'Are you sure you want to clear your entire watch history?',
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontFamily: AppFonts.gilroyMedium,
            ),
          ),
          actions: [
            TextButton(
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontFamily: AppFonts.gilroyBold,
                ),
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              child: Text(
                'Clear',
                style: TextStyle(
                  color: theme.colorScheme.error,
                  fontFamily: AppFonts.gilroyBold,
                ),
              ),
              onPressed: () {
                Provider.of<ProfileProvider>(context, listen: false)
                    .clearWatchHistory();
                Navigator.of(context).pop();
              },
            ),
          ],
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
          'Watch History',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontFamily: AppFonts.gilroyBold,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.delete_outline,
              color: theme.colorScheme.onSurface,
            ),
            onPressed: _clearAllHistory,
          ),
        ],
      ),
      body: Consumer<ProfileProvider>(
        builder: (context, profileProvider, child) {
          if (profileProvider.isLoading) {
            return Center(
              child: CircularProgressIndicator(
                color: theme.colorScheme.primary,
              ),
            );
          }

          var watchHistory = profileProvider.watchHistory;
          if (watchHistory.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.history,
                    size: 64,
                    color: theme.colorScheme.onSurface.withOpacity(0.5),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No watch history yet',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface,
                      fontFamily: AppFonts.gilroyBold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Videos you watch will appear here',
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

          var groupedHistory = _groupWatchHistory(watchHistory);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (groupedHistory['Today']?.isNotEmpty ?? false)
                _buildSection('Today', groupedHistory['Today']!),
              if (groupedHistory['Yesterday']?.isNotEmpty ?? false)
                _buildSection('Yesterday', groupedHistory['Yesterday']!),
              if (groupedHistory['Older']?.isNotEmpty ?? false)
                _buildSection('Older', groupedHistory['Older']!),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSection(String title, List<Vision> visions) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12.0),
          child: Text(
            title,
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontFamily: AppFonts.gilroyBold,
              fontSize: 18,
            ),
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
                  padding: const EdgeInsets.only(right: 20.0),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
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
              ),
            )),
      ],
    );
  }

  Map<String, List<Vision>> _groupWatchHistory(List<Vision> watchHistory) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    return {
      'Today': watchHistory
          .where((vision) => vision.watchedAt != null && vision.watchedAt!.isAfter(today))
          .toList(),
      'Yesterday': watchHistory
          .where((vision) =>
              vision.watchedAt != null &&
              vision.watchedAt!.isAfter(yesterday) &&
              vision.watchedAt!.isBefore(today))
          .toList(),
      'Older': watchHistory
          .where((vision) => vision.watchedAt != null && vision.watchedAt!.isBefore(yesterday))
          .toList(),
    };
  }
}
