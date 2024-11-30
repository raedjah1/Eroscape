import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  _NotificationSettingsScreenState createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  late SharedPreferences _prefs;
  bool _subscriptions = false;
  bool _recommendedVisions = true;
  bool _replies = false;
  bool _activityOnVisions = false;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    _prefs = await SharedPreferences.getInstance();
    setState(() {
      _subscriptions = _prefs.getBool('notifications_subscriptions') ?? false;
      _recommendedVisions =
          _prefs.getBool('notifications_recommended_visions') ?? true;
      _replies = _prefs.getBool('notifications_replies') ?? false;
      _activityOnVisions =
          _prefs.getBool('notifications_activity_on_visions') ?? false;
    });
  }

  Future<void> _savePreference(String key, bool value) async {
    await _prefs.setBool(key, value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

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
            _subscriptions,
            (bool value) {
              setState(() {
                _subscriptions = value;
              });
              _savePreference('notifications_subscriptions', value);
            },
          ),
          _buildSwitchListTile(
            'Recommended Visions',
            'Notify me of Visions I might be interested in watching',
            _recommendedVisions,
            (bool value) {
              setState(() {
                _recommendedVisions = value;
              });
              _savePreference('notifications_recommended_visions', value);
            },
          ),
          _buildSwitchListTile(
            'Replies to my comments',
            'Notify me about replies to my comments',
            _replies,
            (bool value) {
              setState(() {
                _replies = value;
              });
              _savePreference('notifications_replies', value);
            },
          ),
          _buildSwitchListTile(
            'Activity on my Visions',
            'Notify me about comments and other activity on visions I\'ve posted',
            _activityOnVisions,
            (bool value) {
              setState(() {
                _activityOnVisions = value;
              });
              _savePreference('notifications_activity_on_visions', value);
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
