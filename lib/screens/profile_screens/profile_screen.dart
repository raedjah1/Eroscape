import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'upload_profile_picture_screen.dart'; // Import the screen for uploading profile pictures

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _profileImageUrl;
  String _username = 'Loading...';

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      _profileImageUrl = prefs.getString('profile_picture_url');
      _username = prefs.getString('username') ?? 'User';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                GestureDetector(
                  onTap: () {
                    // Navigate to the UploadProfilePictureScreen when the user clicks the profile image
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => UploadProfilePictureScreen(),
                      ),
                    );
                  },
                  child: CircleAvatar(
                    radius: 60,
                    backgroundImage: _profileImageUrl != null && _profileImageUrl!.isNotEmpty
                        ? NetworkImage(_profileImageUrl!)
                        : const AssetImage('assets/images/profileIcon.PNG') as ImageProvider,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _username,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '1M Subscribers',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
                ), // Replace with dynamic subscriber count if available
                const SizedBox(height: 24),
                _buildProfileOption(
                  theme,
                  Icons.create_rounded,
                  'Switch To Creator Mode',
                      () {
                    // Handle Switch to Creator Mode
                  },
                  isPrimary: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 0),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                _buildProfileOption(theme, Icons.videogame_asset_rounded, 'Connect VR', () {
                  // Handle Connect VR
                }),
                _buildProfileOption(theme, Icons.download_rounded, 'My Downloads', () {
                  // Handle My Downloads
                }),
                _buildProfileOption(theme, Icons.settings_rounded, 'Settings', () {
                  // Handle Settings
                }),
                _buildProfileOption(theme, Icons.subscriptions_rounded, 'Purchases and subscriptions', () {
                  // Handle Purchases and subscriptions
                }),
                _buildProfileOption(theme, Icons.history_rounded, 'Watch history', () {
                  // Handle Watch history
                }),
                _buildProfileOption(theme, Icons.privacy_tip_rounded, 'Privacy Policy', () {
                  // Handle Privacy Policy
                }),
                _buildProfileOption(theme, Icons.rule_rounded, 'Terms of Use', () {
                  // Handle Terms of Use
                }),
                _buildProfileOption(theme, Icons.support_rounded, 'Get support', () {
                  // Handle Get support
                }),
                const SizedBox(height: 0),
                ElevatedButton(
                  onPressed: () {
                    // Handle log out
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.error.withOpacity(0.1),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Log Out',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.error,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileOption(ThemeData theme, IconData icon, String title, VoidCallback onTap,
      {bool isPrimary = false}) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 0),
      child: ListTile(
        leading: Icon(icon, color: isPrimary ? theme.colorScheme.primary : theme.colorScheme.onSurface),
        title: Text(
          title,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: isPrimary ? theme.colorScheme.primary : theme.colorScheme.onSurface,
            fontWeight: isPrimary ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios_rounded,
          color: isPrimary ? theme.colorScheme.primary : theme.colorScheme.onSurface,
          size: 16,
        ),
        onTap: onTap,
        tileColor: isPrimary ? theme.colorScheme.primary.withOpacity(0.1) : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }
}
