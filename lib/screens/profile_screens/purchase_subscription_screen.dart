import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/providers/PaymentsProvider.dart';
import 'package:pov/providers/SubscriptionProvider.dart';
import 'package:pov/screens/creator_screens/creator_profile_screen.dart';
import 'package:pov/screens/spectator_screens/pov_credits_store_screen.dart';
import 'package:pov/widgets/subscriptions/ShimmerSubscriptionCard.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';

class PurchasesAndSubscriptionsScreen extends StatefulWidget {
  const PurchasesAndSubscriptionsScreen({super.key});

  @override
  _PurchasesAndSubscriptionsScreenState createState() =>
      _PurchasesAndSubscriptionsScreenState();
}

class _PurchasesAndSubscriptionsScreenState
    extends State<PurchasesAndSubscriptionsScreen> {
  bool _isLoading = true;
  late ScrollController _scrollController;
  DateTime? _lastCheckedSubscriptionTime;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSubscriptions();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final subscriptionProvider = Provider.of<SubscriptionProvider>(context, listen: false);
    final currentChangeTime = subscriptionProvider.lastSubscriptionChangeTime;
    
    if (_lastCheckedSubscriptionTime == null || 
        _lastCheckedSubscriptionTime!.isBefore(currentChangeTime)) {
      _loadSubscriptions();
      _lastCheckedSubscriptionTime = currentChangeTime;
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent * 0.8) {
      final subscriptionProvider = Provider.of<SubscriptionProvider>(context, listen: false);
      if (!subscriptionProvider.isLoading && subscriptionProvider.hasMoreSubscribedCreators) {
        subscriptionProvider.fetchSubscribedCreators();
      }
    }
  }

  Future<void> _loadSubscriptions() async {
    setState(() {
      _isLoading = true;
    });
    
    final subscriptionProvider =
        Provider.of<SubscriptionProvider>(context, listen: false);
    await subscriptionProvider.refreshSubscribedCreators();
    
    // Update the last checked time
    _lastCheckedSubscriptionTime = subscriptionProvider.lastSubscriptionChangeTime;
    
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _onRefresh() async {
    await _loadSubscriptions();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subscriptionProvider = Provider.of<SubscriptionProvider>(context);
    final paymentsProvider = Provider.of<PaymentsProvider>(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Credits & Subscriptions',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontFamily: AppFonts.gilroyBold,
            fontSize: 20,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        child: SingleChildScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionTitle(context, 'Credit Balance'),
                _buildCreditInfo(context, paymentsProvider),
                const SizedBox(height: 24),
                _buildSectionTitle(context, 'Subscriptions'),
                _buildSubscriptionsList(context, subscriptionProvider),
                if (subscriptionProvider.isLoading && !_isLoading)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        title,
        style: TextStyle(
          color: theme.colorScheme.onSurface,
          fontFamily: AppFonts.gilroyBold,
          fontSize: 18,
        ),
      ),
    );
  }

  Widget _buildCreditInfo(BuildContext context, PaymentsProvider paymentsProvider) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.colorScheme.outline),
        ),
          child: Column(
          children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Current Balance',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface,
                      fontFamily: AppFonts.gilroyMedium,
                      fontSize: 16,
                    ),
                  ),
                  Row(
                    children: [
                      SvgPicture.asset(
                        'assets/icons/pov_coin.svg',
                    width: 24,
                    height: 24,
                      ),
                      const SizedBox(width: 4),
            Text(
                        paymentsProvider.creditBalance.toString(),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Monthly Reset Amount',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface,
                      fontFamily: AppFonts.gilroyMedium,
                      fontSize: 16,
                    ),
                  ),
                  Row(
                    children: [
                      SvgPicture.asset(
                        'assets/icons/pov_coin.svg',
                        width: 24,
                        height: 24,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        (paymentsProvider.currentSubscriptionTier != null ? 100 : 0).toString(),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const POVCreditsStoreScreen()),
            );
          },
                style: ElevatedButton.styleFrom(
            backgroundColor: theme.colorScheme.primary,
            minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
                ),
          ),
          child: LocalizedText(
            AppStrings.getMoreCredits,
            style: const TextStyle(
              color: Colors.white,
              fontFamily: AppFonts.gilroyBold,
              fontSize: 16,
            ),
          ),
              ),
            ],
    );
  }

  Widget _buildSubscriptionsList(
      BuildContext context, SubscriptionProvider subscriptionProvider) {
    if (_isLoading) {
      return Column(
        children: List.generate(
          3,
          (index) => const ShimmerSubscriptionCard(),
        ),
      );
    }

    if (subscriptionProvider.subscribedCreators.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        alignment: Alignment.center,
        child: Text(
          'No subscriptions yet',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
            fontFamily: AppFonts.gilroyMedium,
            fontSize: 16,
          ),
        ),
      );
    }

    return Column(
      children: subscriptionProvider.subscribedCreators
          .map((creator) => _buildSubscriptionTile(context, creator))
          .toList(),
    );
  }

  Widget _buildSubscriptionTile(BuildContext context, Creator creator) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CreatorProfileScreen(creator: creator),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundImage: CachedNetworkImageProvider(creator.profilePicUrl ??
                  'assets/images/profile_placeholder.png'),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        creator.username!,
                        style: TextStyle(
                          color: theme.colorScheme.onSurface,
                          fontFamily: AppFonts.gilroyBold,
                          fontSize: 16,
                        ),
                      ),
                      if (creator.isVerified)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Icon(
                            Icons.verified,
                            color: theme.colorScheme.primary,
                            size: 16,
                          ),
                        ),
                    ],
                  ),
                  creator.subscriptionType?.toLowerCase() == 'paid' 
                  ? Row(
                      children: [
                        SvgPicture.asset(
                          'assets/icons/pov_coin.svg',
                          width: 16,
                          height: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${(creator.subscriptionPrice).toInt()} per month',
                          style: TextStyle(
                            color: theme.colorScheme.primary,
                            fontFamily: AppFonts.gilroyMedium,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    )
                  : Text(
                      'Free',
                      style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontFamily: AppFonts.gilroyMedium,
                        fontSize: 14,
                      ),
                    ),
                  if (creator.subscriptionRenewalDate != null || creator.subscriptionEndDate != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 14,
                            color: theme.colorScheme.onSurface.withOpacity(0.7),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            creator.subscriptionRenewalDate != null
                                ? 'Renews on ${_formatDate(creator.subscriptionRenewalDate!)}'
                                : 'Ends on ${_formatDate(creator.subscriptionEndDate!)}',
                            style: TextStyle(
                              color: theme.colorScheme.onSurface.withOpacity(0.7),
                              fontFamily: AppFonts.gilroyMedium,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            SizedBox(
              width: 95,
              child: ElevatedButton(
                onPressed: () => _unsubscribe(creator),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF5252),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                ),
                child: const Text(
                  'Unsubscribe',
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: AppFonts.gilroyMedium,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _unsubscribe(Creator creator) async {
    try {
      final subscriptionProvider =
          Provider.of<SubscriptionProvider>(context, listen: false);

      // Show confirmation dialog for paid subscriptions
      if (creator.subscriptionType?.toLowerCase() == 'paid') {
        final bool? confirm = await showDialog<bool>(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Text('Unsubscribe from ${creator.username}'),
              content: Text(
                'You will continue to have access to this content until the end of your current billing cycle${creator.subscriptionEndDate != null ? ' (${_formatDate(creator.subscriptionEndDate!)})' : ''}.',
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('CANCEL'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('UNSUBSCRIBE'),
                ),
              ],
            );
          },
        );

        if (confirm != true) {
          return; // User canceled the unsubscribe action
        }
      }

      final result = await subscriptionProvider.unsubscribe(creator.pk);
      if (result['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text('Successfully unsubscribed from ${creator.username}')),
        );
      } else {
        throw Exception('Failed to update subscription status');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'Failed to unsubscribe from ${creator.username}: ${e.toString()}')),
      );
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
  
  // Format date to a more readable format
  String _formatDate(DateTime date) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}
