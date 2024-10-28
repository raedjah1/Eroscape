import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({Key? key}) : super(key: key);

  @override
  _NotificationSettingsScreenState createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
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
      _recommendedVisions = _prefs.getBool('notifications_recommended_visions') ?? true;
      _replies = _prefs.getBool('notifications_replies') ?? false;
      _activityOnVisions = _prefs.getBool('notifications_activity_on_visions') ?? false;
    });
  }

  Future<void> _savePreference(String key, bool value) async {
    await _prefs.setBool(key, value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Notifications',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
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

  Widget _buildSwitchListTile(String title, String subtitle, bool value, Function(bool) onChanged) {
    return ListTile(
      title: Text(
        title,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: Colors.grey[400], fontSize: 12),
      ),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: Theme.of(context).colorScheme.primary,
        inactiveThumbColor: Colors.grey[400],
        inactiveTrackColor: Colors.grey[700],
      ),
    );
  }
}


