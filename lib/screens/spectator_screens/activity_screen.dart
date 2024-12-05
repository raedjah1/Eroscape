import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/widgets/activity/activity_card.dart';
import 'package:pov/models/activity_item.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  _ActivityScreenState createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ProfileProvider>(context, listen: false).loadActivities();
    });
  }

  void _removeActivity(ActivityItem activity) {
    Provider.of<ProfileProvider>(context, listen: false)
        .removeActivity(activity.pk)
        .then((success) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Activity removed successfully'),
            backgroundColor: Theme.of(context).colorScheme.secondary,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to remove activity'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'Activity',
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.onSurface,
          ),
        ),
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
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

          var activities = profileProvider.activities;
          var groupedActivities = _groupActivities(activities);

          // Add some test events if the list is empty
          if (activities.isEmpty) {
            final testActivities = [
              ActivityItem(
                creator: Creator(
                  pk: 1,
                  username: 'JohnDoe',
                  profilePicUrl: 'https://example.com/avatar1.jpg',
                  bio: 'Test bio',
                  isVerified: true,
                  subscriptionPrice: 5.99,
                  subscribers: 1000,
                  totalLikes: 5000,
                  totalViews: 10000,
                  coverPicUrl: 'https://example.com/cover1.jpg',
                ),
                text: 'liked your vision',
                createdAt: DateTime.now().subtract(const Duration(hours: 2)),
                imageUrl:
                    'https://images.pexels.com/photos/28838755/pexels-photo-28838755/free-photo-of-stylish-woman-in-white-blazer-outdoors.jpeg',
                pk: 2,
              ),
              ActivityItem(
                creator: Creator(
                  pk: 2,
                  username: 'JaneSmith',
                  profilePicUrl: 'https://example.com/avatar2.jpg',
                  bio: 'Another test bio',
                  isVerified: false,
                  subscriptionPrice: 3.99,
                  subscribers: 500,
                  totalLikes: 2000,
                  totalViews: 5000,
                  coverPicUrl: 'https://example.com/cover2.jpg',
                ),
                text: 'commented on your vision: "Great work!"',
                createdAt: DateTime.now().subtract(const Duration(days: 1)),
                pk: 1,
              ),
              ActivityItem(
                creator: Creator(
                  pk: 3,
                  username: 'AliceJohnson',
                  profilePicUrl: 'https://example.com/avatar3.jpg',
                  bio: 'Yet another test bio',
                  isVerified: true,
                  subscriptionPrice: 7.99,
                  subscribers: 2000,
                  totalLikes: 8000,
                  totalViews: 15000,
                  coverPicUrl: 'https://example.com/cover3.jpg',
                ),
                text: 'started following you',
                createdAt: DateTime.now().subtract(const Duration(days: 3)),
                pk: 0,
              ),
            ];

            activities = testActivities;
            groupedActivities = _groupActivities(activities);
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (groupedActivities['Today']?.isNotEmpty ?? false)
                _buildSection('Today', groupedActivities['Today']!),
              if (groupedActivities['Yesterday']?.isNotEmpty ?? false)
                _buildSection('Yesterday', groupedActivities['Yesterday']!),
              if (groupedActivities['Older']?.isNotEmpty ?? false)
                _buildSection('Older', groupedActivities['Older']!),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSection(String title, List<ActivityItem> activities) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        ...activities
            .map((activity) => Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Dismissible(
                    key: Key(activity.hashCode.toString()),
                    direction: DismissDirection.endToStart,
                    onDismissed: (direction) {
                      _removeActivity(activity);
                    },
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20.0),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.error,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.delete,
                        color: theme.colorScheme.onError,
                      ),
                    ),
                    child: ActivityCard(activity: activity),
                  ),
                ))
            ,
      ],
    );
  }

  Map<String, List<ActivityItem>> _groupActivities(
      List<ActivityItem> activities) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    return {
      'Today': activities
          .where((activity) => activity.createdAt.isAfter(today))
          .toList(),
      'Yesterday': activities
          .where((activity) =>
              activity.createdAt.isAfter(yesterday) &&
              activity.createdAt.isBefore(today))
          .toList(),
      'Older': activities
          .where((activity) => activity.createdAt.isBefore(yesterday))
          .toList(),
    };
  }
}
