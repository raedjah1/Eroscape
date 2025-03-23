import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/ProfileProvider.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  _NotificationSettingsScreenState createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final profileProvider = Provider.of<ProfileProvider>(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Notifications',
          style: TextStyle(
              color: colorScheme.onSurface, fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        children: [
          _buildSwitchListTile(
            'Subscriptions',
            'Notify me about activity from the channels I\'m subscribed to',
            profileProvider.notifySubscriptions,
            (bool value) async {
              final success = await profileProvider.updateNotificationSetting(
                'notify_subscriptions',
                value,
              );
              if (!success) {
                // Optionally show an error message
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Failed to update notification settings'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              }
            },
          ),
          _buildSwitchListTile(
            'Recommended Visions',
            'Notify me of Visions I might be interested in watching',
            profileProvider.notifyRecommendedVisions,
            (bool value) async {
              final success = await profileProvider.updateNotificationSetting(
                'notify_recommended_visions',
                value,
              );
              if (!success) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Failed to update notification settings'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              }
            },
          ),
          _buildSwitchListTile(
            'Replies to my comments',
            'Notify me about replies to my comments',
            profileProvider.notifyCommentReplies,
            (bool value) async {
              final success = await profileProvider.updateNotificationSetting(
                'notify_comment_replies',
                value,
              );
              if (!success) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Failed to update notification settings'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              }
            },
          ),
          _buildSwitchListTile(
            'Activity on my Visions',
            'Notify me about comments and other activity on visions I\'ve posted',
            profileProvider.notifyVisionActivity,
            (bool value) async {
              final success = await profileProvider.updateNotificationSetting(
                'notify_vision_activity',
                value,
              );
              if (!success) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Failed to update notification settings'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchListTile(
      String title, String subtitle, bool value, Function(bool) onChanged) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListTile(
      title: Text(
        title,
        style: TextStyle(
            color: colorScheme.onSurface, fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
            color: colorScheme.onSurface.withOpacity(0.6), fontSize: 12),
      ),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: colorScheme.primary,
        inactiveThumbColor: colorScheme.onSurface.withOpacity(0.4),
        inactiveTrackColor: colorScheme.onSurface.withOpacity(0.2),
      ),
    );
  }
}
