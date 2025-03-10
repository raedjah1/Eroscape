import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/screens/authentication_screens/login_screen.dart';
import 'package:pov/screens/creator/main_screen.dart';
import 'package:pov/screens/creator_screens/analytics_screen.dart';
import 'package:pov/screens/profile_screens/get_support_screen.dart';
import 'package:pov/screens/profile_screens/ppv_collection_screen.dart';
import 'package:pov/screens/profile_screens/privacy_policy_screen.dart';
import 'package:pov/screens/profile_screens/purchase_subscription_screen.dart';
import 'package:pov/screens/profile_screens/settings_screen.dart';
import 'package:pov/screens/profile_screens/terms_of_use_screen.dart';
import 'package:pov/screens/profile_screens/watch_history_screen.dart';
import 'package:pov/screens/spectator_screens/home_screen.dart';
import 'package:pov/screens/spectator_screens/pov_credits_store_screen.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'upload_profile_picture_screen.dart';
import 'connect_vr_screen.dart';
import 'package:pov/screens/profile_screens/choose_interests.dart';
import 'package:pov/screens/creator_screens/promotions_screen.dart';
import 'package:pov/screens/creator_screens/manage_subscriptions_screen.dart';
import 'package:pov/screens/creator_screens/withdraw_earnings_screen.dart';
import 'package:pov/providers/PaymentsProvider.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pov/themes/constants.dart';

class ProfileScreen extends StatefulWidget {
  final bool showBackButton;
  const ProfileScreen({super.key, this.showBackButton = false});

  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final profileProvider =
          Provider.of<ProfileProvider>(context, listen: false);
      if (!profileProvider.isInitialized) {
        profileProvider.refreshAllData();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: widget.showBackButton
            ? IconButton(
                icon:
                    Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              )
            : null,
      ),
      extendBodyBehindAppBar: true,
      body: Consumer<ProfileProvider>(
        builder: (context, profileProvider, child) {
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    // Banner and Profile Picture Section
                    _buildProfileHeader(theme, profileProvider),
                    
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          // Space for profile picture overflow
                          const SizedBox(height: 50),
                          
                          // Username
                          Text(
                            profileProvider.username ?? 'User',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: theme.colorScheme.onSurface,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          
                          // Reduced spacing between username and credits
                          const SizedBox(height: 8),
                          
                          // Show credits display in both creator and spectator modes
                          Consumer<PaymentsProvider>(
                            builder: (context, paymentsProvider, _) => Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                SvgPicture.asset(
                                  'assets/icons/pov_coin.svg',
                                  width: 18,
                                  height: 18,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  paymentsProvider.creditBalance.toString(),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: theme.colorScheme.onSurface,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const POVCreditsStoreScreen(),
                                    ),
                                  ),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 8),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Text('Get More', style: theme.textTheme.titleMedium?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),),
                                ),
                              ],
                            ),
                          ),
                          
                          // Reduced spacing before mode switch button
                          const SizedBox(height: 16),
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
                                    profileProvider.toggleCreatorMode();
                                    final prefs =
                                        await SharedPreferences.getInstance();
                                    prefs.setString('user_mode',
                                        !isCreatorMode ? 'creator' : 'spectator');

                                    if (!mounted) return;

                                    Navigator.of(context).pushAndRemoveUntil(
                                      MaterialPageRoute(
                                        builder: (context) => !isCreatorMode
                                            ? const CreatorMainScreen()
                                            : HomeScreen(),
                                      ),
                                      (Route<dynamic> route) => false,
                                    );
                                  } catch (e) {
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                          content:
                                              Text('Failed to switch mode: $e')),
                                    );
                                  }
                                },
                                isPrimary: true,
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(16.0),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildProfileOption(
                      theme,
                      Icons.videogame_asset_rounded,
                      'Connect VR',
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => ConnectVRScreen()),
                      ),
                    ),
                    _buildProfileOption(
                      theme,
                      Icons.settings_rounded,
                      'Settings',
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const SettingsScreen()),
                      ),
                    ),
                    Consumer<ProfileProvider>(
                      builder: (context, profileProvider, _) {
                        if (profileProvider.isCreatorMode) {
                          return Column(
                            children: [
                              _buildProfileOption(
                                theme,
                                Icons.people_outline,
                                'Manage Subscriptions',
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const ManageSubscriptionsScreen(),
                                  ),
                                ),
                              ),
                              _buildProfileOption(
                                theme,
                                Icons.account_balance_wallet,
                                'Withdraw Earnings',
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const WithdrawEarningsScreen(),
                                  ),
                                ),
                              ),
                            ],
                          );
                        } else {
                          return Column(
                            children: [
                              _buildProfileOption(
                                theme,
                                Icons.subscriptions_rounded,
                                'Purchases and subscriptions',
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const PurchasesAndSubscriptionsScreen(),
                                  ),
                                ),
                              ),
                              _buildProfileOption(
                                theme,
                                Icons.video_library_rounded,
                                'PPV Collection',
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const PPVCollectionScreen(),
                                  ),
                                ),
                              ),
                              _buildProfileOption(
                                theme,
                                Icons.history_rounded,
                                'Watch history',
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (context) =>
                                          WatchHistoryScreen()),
                                ),
                              ),
                            ],
                          );
                        }
                      },
                    ),
                    _buildProfileOption(
                      theme,
                      Icons.privacy_tip_rounded,
                      'Privacy Policy',
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const PrivacyPolicyScreen(),
                        ),
                      ),
                    ),
                    _buildProfileOption(
                      theme,
                      Icons.rule_rounded,
                      'Terms of Use',
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const TermsOfUseScreen(),
                        ),
                      ),
                    ),
                    _buildProfileOption(
                      theme,
                      Icons.support_rounded,
                      'Get Support',
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const GetSupportScreen(),
                        ),
                      ),
                    ),
                    _buildProfileOption(
                      theme,
                      Icons.interests,
                      'Choose Interests',
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ChooseInterestsScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        final profileProvider = Provider.of<ProfileProvider>(
                            context,
                            listen: false);
                        profileProvider.clearUserData();

                        SharedPreferences.getInstance().then((prefs) {
                          prefs.remove('auth_token');
                          prefs.remove('username');
                        });

                        final apiService = Provider.of<APIIntegrationService>(
                          context,
                          listen: false,
                        );
                        apiService.token = '';

                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(
                              builder: (context) => const LoginScreen()),
                          (Route<dynamic> route) => false,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.errorContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Log Out',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onErrorContainer,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildProfileHeader(ThemeData theme, ProfileProvider profileProvider) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        // Banner Background
        Container(
          height: 180,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: profileProvider.coverPicUrl != null && profileProvider.coverPicUrl!.isNotEmpty
                  ? [
                      primaryColorLight.withOpacity(0.8),
                      theme.colorScheme.surface,
                    ]
                  : [
                      primaryColorLight.withOpacity(0.8),
                      theme.colorScheme.surface,
                    ],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Cover Image with Gradient Overlay
              if (profileProvider.coverPicUrl != null && profileProvider.coverPicUrl!.isNotEmpty)
                Opacity(
                  opacity: 0.7, // Subtle banner visibility
                  child: CachedNetworkImage(
                    imageUrl: profileProvider.coverPicUrl!,
                    fit: BoxFit.cover,
                    errorWidget: (context, url, error) => Container(),
                  ),
                ),
              // Gradient Overlay for better text visibility
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      theme.colorScheme.surface.withOpacity(0.9),
                    ],
                    stops: const [0.5, 1.0],
                  ),
                ),
              ),
              // Decorative streaks/patterns (optional)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.transparent,
                        primaryColorLight.withOpacity(0.2),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        
        // Profile Picture
        Positioned(
          bottom: -60,
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: theme.colorScheme.surface.withOpacity(0.7),
                width: 1.5,
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  theme.colorScheme.surface.withOpacity(0.4),
                  theme.colorScheme.surface.withOpacity(0.1),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.12),
                  blurRadius: 10,
                  spreadRadius: 0.5,
                ),
              ],
            ),
            child: Container(
              padding: const EdgeInsets.all(1), // Minimal padding for subtle glow effect
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    primaryColorLight.withOpacity(0.15),
                    Colors.transparent,
                  ],
                ),
              ),
              child: CircleAvatar(
                radius: 60,
                backgroundColor: theme.colorScheme.surface.withOpacity(0.5),
                backgroundImage: profileProvider.profilePicUrl != null &&
                        profileProvider.profilePicUrl!.isNotEmpty
                    ? CachedNetworkImageProvider(profileProvider.profilePicUrl!)
                    : const AssetImage('assets/images/fox_logo.png')
                        as ImageProvider,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileOption(
    ThemeData theme,
    IconData icon,
    String title,
    VoidCallback onTap, {
    bool isPrimary = false,
  }) {
    final color =
        isPrimary ? theme.colorScheme.primary : theme.colorScheme.onSurface;
    final backgroundColor = isPrimary ? theme.colorScheme.surface : null;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(
          title,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: color,
            fontWeight: isPrimary ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios_rounded,
          color: color,
          size: 16,
        ),
        onTap: onTap,
        tileColor: backgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: isPrimary ? BorderSide(color: color) : BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      ),
    );
  }
}
