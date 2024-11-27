import 'package:flutter/material.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/screens/authentication_screens/login_screen.dart';
import 'package:pov/screens/creator/main_screen.dart';
import 'package:pov/screens/creator_screens/analytics_screen.dart';
import 'package:pov/screens/profile_screens/get_support_screen.dart';
import 'package:pov/screens/profile_screens/privacy_policy_screen.dart';
import 'package:pov/screens/profile_screens/purchase_subscription_screen.dart';
import 'package:pov/screens/profile_screens/settings_screen.dart';
import 'package:pov/screens/profile_screens/terms_of_use_screen.dart';
import 'package:pov/screens/profile_screens/watch_history_screen.dart';
import 'package:pov/screens/spectator_screens/home_screen.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'upload_profile_picture_screen.dart';
import 'connect_vr_screen.dart';

class ProfileScreen extends StatefulWidget {
  final bool showBackButton;
  const ProfileScreen({Key? key, this.showBackButton = false})
      : super(key: key);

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
        leading: widget.showBackButton
            ? IconButton(
                icon:
                    Icon(Icons.arrow_back, color: theme.colorScheme.onSurface),
                onPressed: () {
                  Navigator.pop(context);
                },
              )
            : null,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 60,
                  backgroundImage:
                      _profileImageUrl != null && _profileImageUrl!.isNotEmpty
                          ? NetworkImage(_profileImageUrl!)
                          : const AssetImage('assets/images/Creator.png')
                              as ImageProvider,
                ),
                const SizedBox(height: 16),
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
                ),
                const SizedBox(height: 24),
                Consumer<ProfileProvider>(
                    builder: (context, profileProvider, _) {
                  final isCreatorMode = profileProvider.isCreatorMode;
                  return _buildProfileOption(
                    theme,
                    isCreatorMode
                        ? Icons.visibility_rounded
                        : Icons.create_rounded,
                    isCreatorMode
                        ? 'Switch to Spectator Mode'
                        : 'Switch to Creator Mode',
                    () async {
                      try {
                        await profileProvider.toggleCreatorMode();
                        if (!mounted) return;

                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => profileProvider.isCreatorMode
                                ? CreatorMainScreen()
                                : HomeScreen(),
                          ),
                        );
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Failed to switch mode: $e')),
                        );
                      }
                    },
                    isPrimary: true,
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 0),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                _buildProfileOption(
                    theme, Icons.videogame_asset_rounded, 'Connect VR', () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => ConnectVRScreen()),
                  );
                }),
                _buildProfileOption(theme, Icons.settings_rounded, 'Settings',
                    () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const SettingsScreen()),
                  );
                }),
                _buildProfileOption(theme, Icons.subscriptions_rounded,
                    'Purchases and subscriptions', () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) =>
                            const PurchasesAndSubscriptionsScreen()),
                  );
                }),
                _buildProfileOption(
                    theme, Icons.history_rounded, 'Watch history', () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => WatchHistoryScreen()),
                  );
                }),
                _buildProfileOption(
                    theme, Icons.privacy_tip_rounded, 'Privacy Policy', () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const PrivacyPolicyScreen()),
                  );
                }),
                _buildProfileOption(theme, Icons.rule_rounded, 'Terms of Use',
                    () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const TermsOfUseScreen()),
                  );
                }),
                _buildProfileOption(theme, Icons.support_rounded, 'Get Support',
                    () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const GetSupportScreen()),
                  );
                }),
                const SizedBox(height: 0),
                ElevatedButton(
                  onPressed: () {
                    // Get the ProfileProvider
                    final profileProvider =
                        Provider.of<ProfileProvider>(context, listen: false);

                    // Clear the user data
                    profileProvider.clearUserData();

                    // Clear the auth token from SharedPreferences
                    SharedPreferences.getInstance().then((prefs) {
                      prefs.remove('auth_token');
                      prefs.remove('username');
                    });

                    // Clear the token from APIIntegrationService
                    final apiService = Provider.of<APIIntegrationService>(
                        context,
                        listen: false);
                    apiService.token = '';

                    // Navigate to the LoginScreen
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (context) => LoginScreen()),
                      (Route<dynamic> route) => false,
                    );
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

  Widget _buildProfileOption(
      ThemeData theme, IconData icon, String title, VoidCallback onTap,
      {bool isPrimary = false}) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        leading: Icon(icon,
            color: isPrimary
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurface),
        title: Text(
          title,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: isPrimary
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurface,
            fontWeight: isPrimary ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios_rounded,
          color: isPrimary
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurface,
          size: 16,
        ),
        onTap: onTap,
        tileColor:
            isPrimary ? theme.colorScheme.primary.withOpacity(0.1) : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }
}
