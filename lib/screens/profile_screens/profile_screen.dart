import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/screens/authentication_screens/login_screen.dart';
import 'package:pov/screens/creator/main_screen.dart';
import 'package:pov/screens/creator_screens/analytics_screen.dart';
import 'package:pov/screens/profile_screens/edit_profile_screen.dart';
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
import 'package:pov/services/navigation_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'upload_profile_picture_screen.dart';
import 'connect_vr_screen.dart';
import 'package:pov/screens/profile_screens/choose_interests.dart';
import 'package:pov/screens/profile_screens/explore_interests_screen.dart';
import 'package:pov/screens/echo_chambers/echo_chambers_screen.dart';
import 'package:pov/screens/creator_screens/promotions_screen.dart';
import 'package:pov/screens/creator_screens/manage_subscriptions_screen.dart';
import 'package:pov/screens/creator_screens/withdraw_earnings_screen.dart';
import 'package:pov/providers/PaymentsProvider.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pov/themes/constants.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:pov/providers/SubscriptionProvider.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';
import 'package:shimmer/shimmer.dart';
import 'package:pov/screens/profile_screens/first_time_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  final bool showBackButton;
  
  const ProfileScreen({
    super.key,
    this.showBackButton = false,
  });

  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isBannerLoading = false;
  StreamSubscription? _subscriptionChangeListener;
  StreamSubscription? _modeChangeListener;

  @override
  void initState() {
    super.initState();
    
    // Immediately initialize providers and trigger data loading
    _initializeData();
    
    // Setup subscription change listener that works across screens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final subscriptionProvider = Provider.of<SubscriptionProvider>(context, listen: false);
      _subscriptionChangeListener = subscriptionProvider.subscriptionChangeStream.listen((_) {
        // When a subscription changes anywhere in the app, force refresh count
        if (mounted) {
          // This will update the UI because we're just forcing a refresh of cached value
          subscriptionProvider.refreshSubscribedCreators();
          setState(() {}); // Ensure UI updates
        }
      });

      // Setup mode change listener to refresh UI when mode changes
      final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
      _modeChangeListener = profileProvider.modeChangeStream.listen((isCreatorMode) {
        // When the user mode changes anywhere in the app
        if (mounted) {
          // Force refresh all profile data to update UI
          profileProvider.refreshAllData();
          setState(() {}); // Ensure UI updates with new mode
        }
      });
    });
  }
  
  @override
  void dispose() {
    // Cancel stream subscriptions to prevent memory leaks
    _subscriptionChangeListener?.cancel();
    _modeChangeListener?.cancel();
    super.dispose();
  }
  
  Future<void> _initializeData() async {
    // Get providers synchronously to ensure they're initialized
    final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
    final subscriptionProvider = Provider.of<SubscriptionProvider>(context, listen: false);
    
    // If not initialized, trigger immediate refresh
    if (!profileProvider.isInitialized) {
      profileProvider.refreshAllData();
    }
    
    // Force immediate loading of cached subscription data
    if (subscriptionProvider.subscribedCreatorsCount == -1) {
      subscriptionProvider.refreshSubscribedCreators();
    }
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
                          
                          // Username with verified badge if applicable
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                profileProvider.username ?? 'User',
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  color: theme.colorScheme.onSurface,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              if (profileProvider.isVerified ?? false)
                                Padding(
                                  padding: const EdgeInsets.only(left: 4),
                                  child: Icon(
                                    Icons.verified,
                                    color: theme.colorScheme.primary,
                                    size: 20,
                                  ),
                                ),
                            ],
                          ),
                          
                          // Bio text if available
                          if (profileProvider.bio != null && profileProvider.bio!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8, bottom: 12),
                              child: Text(
                                profileProvider.bio!,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurface.withOpacity(0.7),
                                  fontWeight: FontWeight.w400,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            
                          // Subscriber/Following counts - Instagram style
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Following count
                                Consumer<SubscriptionProvider>(
                                  builder: (context, subscriptionProvider, _) {
                                    final followingCount = subscriptionProvider.subscribedCreatorsCount;
                                    final isLoading = subscriptionProvider.isLoading;
                                    // Consider it first load if count is the special -1 value (not loaded yet)
                                    final isFirstLoad = followingCount == -1 || !subscriptionProvider.hasLoadedSubscribedCreators;
                                    
                                    return GestureDetector(
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => const PurchasesAndSubscriptionsScreen(),
                                          ),
                                        );
                                      },
                                      child: Column(
                                        children: [
                                          AnimatedSwitcher(
                                            duration: const Duration(milliseconds: 200),
                                            switchInCurve: Curves.easeOut,
                                            switchOutCurve: Curves.easeIn,
                                            transitionBuilder: (Widget child, Animation<double> animation) {
                                              return FadeTransition(
                                                opacity: animation,
                                                child: child,
                                              );
                                            },
                                            child: isFirstLoad
                                                ? Container(
                                                    key: const ValueKey('loading'),
                                                    width: 40,
                                                    height: 30,
                                                    padding: const EdgeInsets.only(top: 4),
                                                    child: Shimmer.fromColors(
                                                      period: const Duration(milliseconds: 400),
                                                      baseColor: theme.colorScheme.onSurface.withOpacity(0.05),
                                                      highlightColor: theme.colorScheme.onSurface.withOpacity(0.15),
                                                      child: Container(
                                                        decoration: BoxDecoration(
                                                          color: theme.colorScheme.onSurface.withOpacity(0.1),
                                                          borderRadius: BorderRadius.circular(4),
                                                        ),
                                                      ),
                                                    ),
                                                  )
                                                : Text(
                                                    '${followingCount < 0 ? 0 : followingCount}',
                                                    key: const ValueKey('data'),
                                                    style: theme.textTheme.titleLarge?.copyWith(
                                                      color: theme.colorScheme.onSurface,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                          ),
                                          LocalizedText(
                                            AppStrings.following,
                                            style: theme.textTheme.bodyMedium?.copyWith(
                                              color: theme.colorScheme.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                                
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 20),
                                  child: Container(
                                    height: 30,
                                    width: 1,
                                    color: theme.colorScheme.onSurface.withOpacity(0.1),
                                  ),
                                ),
                                
                                // Subscribers count - Only listen to ProfileProvider for this part
                                Consumer<ProfileProvider>(
                                  builder: (context, profileProvider, _) {
                                    final isFirstLoad = !profileProvider.hasSubscriberCount;
                                    
                                    return GestureDetector(
                                      onTap: () {
                                        // TODO: Navigate to subscribers list
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: LocalizedText(AppStrings.comingSoonViewSubscribers),
                                            duration: Duration(seconds: 2),
                                          ),
                                        );
                                      },
                                      child: Column(
                                        children: [
                                          AnimatedSwitcher(
                                            duration: const Duration(milliseconds: 200),
                                            switchInCurve: Curves.easeOut,
                                            switchOutCurve: Curves.easeIn,
                                            transitionBuilder: (Widget child, Animation<double> animation) {
                                              return FadeTransition(
                                                opacity: animation,
                                                child: child,
                                              );
                                            },
                                            child: isFirstLoad
                                                ? Container(
                                                    key: const ValueKey('loading'),
                                                    width: 40, 
                                                    height: 30,
                                                    padding: const EdgeInsets.only(top: 4),
                                                    child: Shimmer.fromColors(
                                                      period: const Duration(milliseconds: 400),
                                                      baseColor: theme.colorScheme.onSurface.withOpacity(0.05),
                                                      highlightColor: theme.colorScheme.onSurface.withOpacity(0.15),
                                                      child: Container(
                                                        decoration: BoxDecoration(
                                                          color: theme.colorScheme.onSurface.withOpacity(0.1),
                                                          borderRadius: BorderRadius.circular(4),
                                                        ),
                                                      ),
                                                    ),
                                                  )
                                                : Text(
                                                    '${profileProvider.subscriberCount}',
                                                    key: const ValueKey('data'),
                                                    style: theme.textTheme.titleLarge?.copyWith(
                                                      color: theme.colorScheme.onSurface,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                          ),
                                          LocalizedText(
                                            AppStrings.subscribers,
                                            style: theme.textTheme.bodyMedium?.copyWith(
                                              color: theme.colorScheme.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          
                          // Subtle divider
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 8),
                            child: Divider(
                              color: theme.colorScheme.onSurface.withOpacity(0.05),
                              thickness: 1,
                            ),
                          ),
                          
                          // Credits display
                          Consumer<PaymentsProvider>(
                            builder: (context, paymentsProvider, _) => Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    theme.colorScheme.primary.withOpacity(0.1),
                                    theme.colorScheme.primary.withOpacity(0.05),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: theme.colorScheme.primary.withOpacity(0.2),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  SvgPicture.asset(
                                    'assets/icons/pov_coin.svg',
                                    width: 24,
                                    height: 24,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    paymentsProvider.creditBalance.toString(),
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      color: theme.colorScheme.onSurface,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  TextButton(
                                    onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => const POVCreditsStoreScreen(),
                                      ),
                                    ),
                                    style: TextButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      minimumSize: Size.zero,
                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: LocalizedText(
                                      AppStrings.getMore,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.primary,
                                        fontWeight: FontWeight.w500,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          
                          // Mode switch button
                          Padding(
                            padding: const EdgeInsets.only(top: 24, bottom: 8),
                            child: Consumer<ProfileProvider>(
                              builder: (context, profileProvider, _) {
                                final isCreatorMode = profileProvider.isCreatorMode;
                                return GestureDetector(
                                  onTap: () async {
                                    try {
                                      // Toggle creator mode in provider
                                      final success = await profileProvider.toggleCreatorMode();
                                      
                                      if (!mounted) return;
                                      
                                      if (success) {
                                        // Get the mode that we're switching to
                                        final isNowCreatorMode = !isCreatorMode;
                                        
                                        Navigator.of(context).pushAndRemoveUntil(
                                          MaterialPageRoute(
                                            builder: (context) => isNowCreatorMode
                                                ? const CreatorMainScreen()
                                                : HomeScreen(),
                                          ),
                                          (Route<dynamic> route) => false,
                                        );
                                      } else {
                                        // Profile setup needed - navigate to setup screen
                                        Navigator.of(context).pushAndRemoveUntil(
                                          MaterialPageRoute(
                                            builder: (context) => FirstTimeProfileScreen(
                                              isCreatorMode: !isCreatorMode,
                                            ),
                                          ),
                                          (Route<dynamic> route) => false,
                                        );
                                      }
                                    } catch (e) {
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                            content:
                                                Text('Failed to switch mode: $e')),
                                      );
                                    }
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.surface,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: theme.colorScheme.onSurface.withOpacity(0.05),
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          isCreatorMode
                                              ? Icons.visibility_rounded
                                              : Icons.create_rounded,
                                          size: 16,
                                          color: theme.colorScheme.primary,
                                        ),
                                        const SizedBox(width: 8),
                                        LocalizedText(
                                          isCreatorMode
                                              ? AppStrings.switchToSpectatorMode
                                              : AppStrings.switchToCreatorMode,
                                          style: theme.textTheme.bodyMedium?.copyWith(
                                            color: theme.colorScheme.primary,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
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
                      AppStrings.connectVR,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => ConnectVRScreen()),
                      ),
                    ),
                    _buildProfileOption(
                      theme,
                      Icons.settings_rounded,
                      AppStrings.settings,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => SettingsScreen(),
                        ),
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
                                AppStrings.manageSubscriptions,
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
                                AppStrings.withdrawEarnings,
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
                                AppStrings.purchasesAndSubscriptions,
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
                                AppStrings.ppvCollection,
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
                                AppStrings.watchHistory,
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
                      AppStrings.privacyPolicy,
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
                      AppStrings.termsOfService,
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
                      AppStrings.support,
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
                      AppStrings.chooseInterests,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ChooseInterestsScreen(),
                        ),
                      ),
                    ),
                    _buildProfileOption(
                      theme,
                      Icons.explore,
                      AppStrings.exploreInterests,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ExploreInterestsScreen()),
                      ),
                    ),
                    _buildProfileOption(
                      theme,
                      Icons.forum_outlined,
                      AppStrings.echoChambers,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const EchoChambersScreen()),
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
                        backgroundColor: Theme.of(context).colorScheme.errorContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: LocalizedText(
                        AppStrings.logOut,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onErrorContainer,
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
        // Banner Background - Clean with no effects
        Container(
          height: 180,
          width: double.infinity,
          color: theme.colorScheme.surface, // Fallback color
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Cover Image - Clean with no overlay
              if (profileProvider.coverPicUrl != null && profileProvider.coverPicUrl!.isNotEmpty)
                CachedNetworkImage(
                  imageUrl: profileProvider.coverPicUrl!,
                  fit: BoxFit.cover,
                  errorWidget: (context, url, error) => Container(
                    color: theme.colorScheme.surface,
                  ),
                ),
              
              // Loading overlay for banner (keep this for UX)
              if (_isBannerLoading)
                Container(
                  color: Colors.black.withOpacity(0.5),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              
              // Banner Edit Button
              Positioned(
                bottom: 10,
                right: 10,
                child: Tooltip(
                  message: AppStrings.editProfile,
                  child: GestureDetector(
                    onTap: _isBannerLoading ? null : () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const EditProfileScreen()),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _isBannerLoading 
                            ? theme.colorScheme.primary.withOpacity(0.4)
                            : theme.colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                      child: _isBannerLoading
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.edit,
                              color: Colors.white,
                              size: 16,
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        
        // Profile Picture - Keep subtle styling for separation
        Positioned(
          bottom: -60,
          child: GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const EditProfileScreen()),
            ),
            child: Tooltip(
              message: AppStrings.editProfile,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: theme.colorScheme.surface,
                    width: 4,
                  ),
                ),
                child: CircleAvatar(
                  radius: 60,
                  backgroundColor: theme.colorScheme.surface,
                  backgroundImage: profileProvider.profilePicUrl != null &&
                          profileProvider.profilePicUrl!.isNotEmpty
                      ? CachedNetworkImageProvider(profileProvider.profilePicUrl!)
                      : const AssetImage('assets/images/fox_logo.png')
                          as ImageProvider,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Method to show image picker options
  void _showImagePickerOptions(BuildContext context, bool isBanner) {
    final theme = Theme.of(context);
    
    showModalBottomSheet(
      context: context,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Expanded(
                      child: LocalizedText(
                        AppStrings.updateBannerImage,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: theme.colorScheme.onSurface),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Divider(height: 1),
              ListTile(
                leading: Icon(Icons.photo_library, color: theme.colorScheme.primary),
                title: LocalizedText(AppStrings.chooseFromGallery),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(context, ImageSource.gallery, true);
                },
              ),
              ListTile(
                leading: Icon(Icons.camera_alt, color: theme.colorScheme.primary),
                title: LocalizedText(AppStrings.takeAPhoto),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(context, ImageSource.camera, true);
                },
              ),
              if (Provider.of<ProfileProvider>(context, listen: false).coverPicUrl?.isNotEmpty ?? false)
                ListTile(
                  leading: Icon(Icons.delete, color: theme.colorScheme.error),
                  title: LocalizedText(AppStrings.removeCurrentBanner),
                  onTap: () {
                    Navigator.pop(context);
                    _removeImage(context, true);
                  },
                ),
              SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
  
  // Method to compress an image file
  Future<File?> _compressImage(File file) async {
    try {
      // Get file extension
      final fileExt = path.extension(file.path).toLowerCase();
      
      // Get temp directory
      final tempDir = await getTemporaryDirectory();
      final targetPath = path.join(tempDir.path, 
          'compressed_${DateTime.now().millisecondsSinceEpoch}$fileExt');
      
      // Determine compression settings for banner
      int quality = 60; // More aggressive for banner
      int minWidth = 800;
      int minHeight = 400;
      
      // Check file size and adjust compression if needed
      final fileSize = await file.length();
      final fileSizeInMB = fileSize / (1024 * 1024);
      
      // If file is very large, compress more aggressively
      if (fileSizeInMB > 4.0) {
        quality = 40;
        minWidth = 600;
        minHeight = 300;
      } else if (fileSizeInMB > 2.0) {
        quality = 50;
        minWidth = 700;
        minHeight = 350;
      }
      
      // Compress the image
      final result = await FlutterImageCompress.compressAndGetFile(
        file.path,
        targetPath,
        quality: quality,
        minWidth: minWidth,
        minHeight: minHeight,
      );
      
      if (result != null) {
        // Check the compressed file size
        final compressedSize = await result.length();
        final compressedSizeInMB = compressedSize / (1024 * 1024);
        print('Original size: ${fileSizeInMB.toStringAsFixed(2)} MB, Compressed size: ${compressedSizeInMB.toStringAsFixed(2)} MB');
        
        return File(result.path);
      }
      return null;
    } catch (e) {
      print('Error compressing image: $e');
      return null;
    }
  }

  // Method to pick and upload an image
  Future<void> _pickImage(BuildContext context, ImageSource source, bool isBanner) async {
    final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
    
    // Show loading indicator
    final loadingSnackBar = SnackBar(
      content: Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          ),
          SizedBox(width: 16),
          LocalizedText(AppStrings.selectingImage),
        ],
      ),
      duration: Duration(seconds: 1),
    );
    
    // Comment out non-critical loading message
    // ScaffoldMessenger.of(context).showSnackBar(loadingSnackBar);
    
    try {
      final ImagePicker picker = ImagePicker();
      
      // Use compression settings for banner
      final XFile? pickedImage = await picker.pickImage(
        source: source,
        // Banner images need more aggressive compression since they're larger
        maxWidth: 800,
        maxHeight: 400,
        imageQuality: 70, // Lower quality for banner to reduce size
      );
      
      if (pickedImage != null) {
        // Show uploading indicator
        final uploadingSnackBar = SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: 16),
              Text('Processing banner...'),
            ],
          ),
          duration: Duration(seconds: 30),
        );
        
        // Comment out non-critical processing message
        // ScaffoldMessenger.of(context).showSnackBar(uploadingSnackBar);
        
        // Set loading state
        setState(() {
          _isBannerLoading = true;
        });
        
        // Convert XFile to File
        File imageFile = File(pickedImage.path);
        
        // Check file size
        final int fileSize = await imageFile.length();
        final double fileSizeInMB = fileSize / (1024 * 1024);
        
        // Compress the image if it's too large
        if (fileSizeInMB > 1.0) {
          // Comment out non-critical compression message
          // ScaffoldMessenger.of(context).hideCurrentSnackBar();
          // ScaffoldMessenger.of(context).showSnackBar(
          //   SnackBar(
          //     content: Text('Image is ${fileSizeInMB.toStringAsFixed(1)} MB. Compressing...'),
          //     backgroundColor: Colors.orange,
          //     duration: Duration(seconds: 2),
          //   )
          // );
          
          // Compress the image
          final File? compressedFile = await _compressImage(imageFile);
          
          if (compressedFile != null) {
            imageFile = compressedFile;
          } else {
            // Comment out non-critical compression failure message
            // ScaffoldMessenger.of(context).hideCurrentSnackBar();
            // ScaffoldMessenger.of(context).showSnackBar(
            //   SnackBar(
            //     content: Text('Image compression failed. Trying with original file...'),
            //     backgroundColor: Colors.orange,
            //     duration: Duration(seconds: 2),
            //   )
            // );
          }
          
          // Show uploading indicator again
          await Future.delayed(Duration(seconds: 2));
          // Comment out non-critical uploading message
          // ScaffoldMessenger.of(context).showSnackBar(
          //   SnackBar(
          //     content: Row(
          //       children: [
          //         SizedBox(
          //           width: 20,
          //           height: 20,
          //           child: CircularProgressIndicator(
          //             strokeWidth: 2,
          //             color: Colors.white,
          //           ),
          //         ),
          //         SizedBox(width: 16),
          //         Text('Uploading banner...'),
          //       ],
          //     ),
          //     duration: Duration(seconds: 30),
          //   )
          // );
        }
        
        // Update the user details with the new image
        final success = await profileProvider.updateUserDetails(
          profileProvider.username ?? 'User',
          profileProvider.bio ?? '',
          null,
          imageFile,
        );
        
        // Dismiss the uploading snackbar
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        
        if (success) {
          // Refresh the profile data to get the updated image URLs
          await profileProvider.refreshAllData();
          
          // Keep success message as it's important for user feedback
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: LocalizedText(AppStrings.bannerUpdatedSuccess),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          // Keep error message as it's important for user feedback
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: LocalizedText(AppStrings.bannerUpdateFailed),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      // Dismiss any existing snackbars
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      
      // Check if the error is related to file size
      final String errorMsg = e.toString();
      if (errorMsg.contains('413') || errorMsg.contains('Too Large')) {
        // Keep error message as it's important for user feedback
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('The image file is too large. Please choose a smaller image or try again with a lower resolution.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 5),
          )
        );
      } else {
        // Keep error message as it's important for user feedback
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          )
        );
      }
    } finally {
      setState(() {
        _isBannerLoading = false;
      });
    }
  }

  // Method to remove the current image
  Future<void> _removeImage(BuildContext context, bool isBanner) async {
    final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
    
    // Show loading indicator
    final loadingSnackBar = SnackBar(
      content: Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          ),
          SizedBox(width: 16),
          Text('Removing banner...'),
        ],
      ),
      duration: Duration(seconds: 30),
    );
    
    // Comment out non-critical loading message
    // ScaffoldMessenger.of(context).showSnackBar(loadingSnackBar);
    
    // Set loading state
    setState(() {
      _isBannerLoading = true;
    });
    
    try {
      // Update user details with null for the image to remove it
      final success = await profileProvider.updateUserDetails(
        profileProvider.username ?? 'User',
        profileProvider.bio ?? '',
        null,
        null,
      );
      
      // Dismiss the loading snackbar
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      
      if (success) {
        // Refresh the profile data to get the updated image URLs
        await profileProvider.refreshAllData();
        
        // Keep success message as it's important for user feedback
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Banner removed successfully'),
            backgroundColor: Colors.green,
          )
        );
      } else {
        // Keep error message as it's important for user feedback
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to remove banner. Please try again.'),
            backgroundColor: Colors.red,
          )
        );
      }
    } catch (e) {
      // Dismiss any existing snackbars
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      
      // Keep error message as it's important for user feedback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        )
      );
    } finally {
      setState(() {
        _isBannerLoading = false;
      });
    }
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
    final backgroundColor = isPrimary 
        ? theme.colorScheme.primary.withOpacity(0.08) 
        : theme.colorScheme.surface;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: isPrimary 
            ? [
                BoxShadow(
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isPrimary 
                ? theme.colorScheme.primary.withOpacity(0.1)
                : theme.colorScheme.onSurface.withOpacity(0.05),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: LocalizedText(
          title,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: color,
            fontWeight: isPrimary ? FontWeight.bold : FontWeight.w500,
            letterSpacing: 0.2,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios_rounded,
          color: color.withOpacity(0.7),
          size: 16,
        ),
        onTap: onTap,
        tileColor: backgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: isPrimary 
              ? BorderSide(color: theme.colorScheme.primary.withOpacity(0.3))
              : BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }
}
