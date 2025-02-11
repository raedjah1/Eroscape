import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pov/models/promotion.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/SubscriptionProvider.dart';
import 'package:pov/providers/PaymentsProvider.dart';
import 'package:pov/screens/spectator_screens/pov_credits_store_screen.dart';
import 'package:shimmer/shimmer.dart';
import 'package:pov/widgets/promotions/promotion_card.dart';

class SubscriptionBottomSheet extends StatefulWidget {
  final int creditCost;
  final int creatorId;

  const SubscriptionBottomSheet({
    super.key,
    required this.creditCost,
    required this.creatorId,
  });

  @override
  State<SubscriptionBottomSheet> createState() => _SubscriptionBottomSheetState();
}

class _SubscriptionBottomSheetState extends State<SubscriptionBottomSheet> {
  late Future<List<Promotion>> _promotionsFuture;

  @override
  void initState() {
    super.initState();
    _promotionsFuture = Provider.of<SubscriptionProvider>(context, listen: false)
        .getCreatorPromotions(widget.creatorId);
  }

  void _showInsufficientCreditsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Insufficient Credits'),
        content: const Text('You don\'t have enough credits to subscribe. Would you like to get more credits?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close subscription sheet
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const POVCreditsStoreScreen(),
                ),
              );
            },
            child: const Text('Get Credits'),
          ),
        ],
      ),
    );
  }

  Widget _buildPromotionCard(BuildContext context, Promotion promotion) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.colorScheme.primary.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(
            promotion.type == PromotionType.discount ? Icons.discount : Icons.card_giftcard,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  promotion.type == PromotionType.discount
                      ? '${promotion.amount.round()}% OFF'
                      : '${promotion.amount.round()} Days Free',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Valid until ${promotion.endDate.toLocal().toString().split(' ')[0]}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
                if (promotion.redemptionLimit.value != -1)
                  Text(
                    '${promotion.redemptionCount}/${promotion.redemptionLimit.value} used',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerPromotionCard(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 120,
                    height: 20,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 150,
                    height: 16,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 80,
                    height: 16,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subscriptionProvider = Provider.of<SubscriptionProvider>(context);
    final paymentsProvider = Provider.of<PaymentsProvider>(context);

    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20.0),
          topRight: Radius.circular(20.0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 5,
          ),
        ],
      ),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 50,
            height: 5,
            decoration: BoxDecoration(
              color: theme.colorScheme.onSurface.withOpacity(0.3),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            "Premium Subscription",
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<Promotion>>(
            future: _promotionsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Shimmer.fromColors(
                      baseColor: Colors.grey[300]!,
                      highlightColor: Colors.grey[100]!,
                      child: Container(
                        width: 150,
                        height: 24,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildShimmerPromotionCard(context),
                    _buildShimmerPromotionCard(context),
                  ],
                );
              }
              
              if (snapshot.hasError) {
                return const SizedBox.shrink();
              }

              final promotions = snapshot.data ?? [];
              if (promotions.isNotEmpty) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Active Promotions',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...promotions.map((promo) => PromotionCard(
                      promotion: promo,
                      isCompact: true,
                    )),
                    const SizedBox(height: 16),
                  ],
                );
              }
              return const SizedBox.shrink();
            },
          ),
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: theme.colorScheme.primary, width: 2),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.primary.withOpacity(0.2),
                  blurRadius: 10,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FutureBuilder<List<Promotion>>(
                  future: _promotionsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(
                        child: Shimmer.fromColors(
                          baseColor: Colors.grey[300]!,
                          highlightColor: Colors.grey[100]!,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 100,
                                height: 40,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final hasPromotion = snapshot.hasData && snapshot.data!.isNotEmpty;
                    final hasDiscount = hasPromotion && snapshot.data!.first.type == PromotionType.discount;
                    final hasFreeTrial = hasPromotion && snapshot.data!.first.type == PromotionType.freeTrial;
                    
                    return Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (hasDiscount || hasFreeTrial) ...[
                              Row(
                                children: [
                                  Text(
                                    '${widget.creditCost}',
                                    style: theme.textTheme.headlineMedium?.copyWith(
                                      color: theme.colorScheme.primary.withOpacity(0.5),
                                      fontWeight: FontWeight.bold,
                                      decoration: TextDecoration.lineThrough,
                                      fontSize: 24,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  SvgPicture.asset(
                                    'assets/icons/pov_coin.svg',
                                    width: 24,
                                    height: 24,
                                    colorFilter: ColorFilter.mode(
                                      theme.colorScheme.primary.withOpacity(0.5),
                                      BlendMode.srcIn,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                ],
                              ),
                              Text(
                                hasFreeTrial ? '0' : '${(widget.creditCost * (1 - snapshot.data!.first.amount / 100)).round()}',
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 32,
                                ),
                              ),
                              const SizedBox(width: 8),
                              SvgPicture.asset(
                                'assets/icons/pov_coin.svg',
                                width: 32,
                                height: 32,
                              ),
                            ] else ...[
                              SvgPicture.asset(
                                'assets/icons/pov_coin.svg',
                                width: 32,
                                height: 32,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${widget.creditCost}',
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          hasFreeTrial 
                              ? 'first ${snapshot.data!.first.amount.round()} days free, then ${widget.creditCost}/month'
                              : '/month',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.primary.withOpacity(0.7),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Your Balance: ',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                    SvgPicture.asset(
                      'assets/icons/pov_coin.svg',
                      width: 20,
                      height: 20,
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
                      child: Text('Get More', style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildFeatureRow(theme, "Unlimited access to exclusive content"),
                _buildFeatureRow(theme, "Early access to new content"),
                _buildFeatureRow(theme, "Direct messaging with creator"),
                _buildFeatureRow(theme, "Priority support"),
                _buildFeatureRow(theme, "Ad-free experience"),
                const SizedBox(height: 24),
                FutureBuilder<List<Promotion>>(
                  future: _promotionsFuture,
                  builder: (context, snapshot) {
                    return ElevatedButton(
                      onPressed: subscriptionProvider.isLoading
                          ? null
                          : () async {
                              final hasPromotion = snapshot.hasData && snapshot.data!.isNotEmpty;
                              final hasFreeTrial = hasPromotion && snapshot.data!.first.type == PromotionType.freeTrial;
                              
                              // Don't check balance for free trial
                              if (!hasFreeTrial && paymentsProvider.creditBalance < widget.creditCost) {
                                _showInsufficientCreditsDialog(context);
                                return;
                              }

                              try {
                                final success = await subscriptionProvider
                                    .subscribe(widget.creatorId, SubscriptionType.paid);

                                if (!context.mounted) return;

                                if (success) {
                                  await subscriptionProvider.fetchSubscriptions();
                                  await paymentsProvider.refreshCreditBalance();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: const Text('Successfully subscribed to premium plan'),
                                      backgroundColor: Theme.of(context).colorScheme.primary,
                                    ),
                                  );
                                  Navigator.pop(context, true);
                                } else {
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: const Text('Failed to subscribe'),
                                        backgroundColor: theme.colorScheme.error,
                                        elevation: 100,
                                        behavior: SnackBarBehavior.floating,
                                        margin: EdgeInsets.only(
                                          bottom: MediaQuery.of(context).size.height * 0.8,
                                          left: 16,
                                          right: 16,
                                        ),
                                      ),
                                    );
                                }
                              } catch (e) {
                                if (!context.mounted) return;
                                
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    SnackBar(
                                      content: Text('Error: ${e.toString()}'),
                                      backgroundColor: theme.colorScheme.error,
                                      elevation: 100,
                                      behavior: SnackBarBehavior.floating,
                                      margin: EdgeInsets.only(
                                        bottom: MediaQuery.of(context).size.height * 0.8,
                                        left: 16,
                                        right: 16,
                                      ),
                                    ),
                                  );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: subscriptionProvider.isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : Text(
                              "Subscribe Now",
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureRow(ThemeData theme, String feature) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Icon(
            Icons.check_circle,
            color: theme.colorScheme.primary,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              feature,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
