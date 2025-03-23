import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pov/models/promotion.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/SubscriptionProvider.dart';
import 'package:pov/providers/PaymentsProvider.dart';
import 'package:pov/screens/spectator_screens/pov_credits_store_screen.dart';
import 'package:shimmer/shimmer.dart';
import 'package:pov/widgets/promotions/promotion_card.dart';
import 'package:pov/widgets/subscriptions/shimmer_subscription_bottom_sheet.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';

class SubscriptionBottomSheet extends StatefulWidget {
  final int creditCost;
  final int creatorId;

  const SubscriptionBottomSheet({
    super.key,
    required this.creditCost,
    required this.creatorId,
  });

  @override
  State<SubscriptionBottomSheet> createState() =>
      _SubscriptionBottomSheetState();
}

class _SubscriptionBottomSheetState extends State<SubscriptionBottomSheet> {
  late Future<List<Promotion>> _promotionsFuture;

  @override
  void initState() {
    super.initState();
    _promotionsFuture =
        Provider.of<SubscriptionProvider>(context, listen: false)
            .getCreatorPromotions(widget.creatorId);
  }

  void _showInsufficientCreditsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Insufficient Credits'),
        content: const Text(
            'You don\'t have enough credits to subscribe. Would you like to get more credits?'),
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subscriptionProvider = Provider.of<SubscriptionProvider>(context);
    final paymentsProvider = Provider.of<PaymentsProvider>(context);
    final endDate = subscriptionProvider.getSubscriptionEndDate(widget.creatorId);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.6,
        minHeight: 0,
      ),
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
      child: SingleChildScrollView(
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
            if (endDate == null) ...[
              FutureBuilder<List<Promotion>>(
                future: _promotionsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const ShimmerSubscriptionBottomSheet();
                  }

                  final promotions = snapshot.data ?? [];
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (promotions.isNotEmpty) ...[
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
                      Container(
                        padding: const EdgeInsets.all(16.0),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                              color: theme.colorScheme.primary, width: 2),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _buildPriceSection(context, promotions),
                            const SizedBox(height: 16),
                            _buildBalanceSection(context, paymentsProvider),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: subscriptionProvider.isLoading
                                  ? null
                                  : () => _handleSubscribe(context, promotions,
                                      subscriptionProvider, paymentsProvider),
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
                                        valueColor: AlwaysStoppedAnimation<Color>(
                                            Colors.white),
                                      ),
                                    )
                                  : Text(
                                      "Subscribe Now",
                                      style: theme.textTheme.labelLarge?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                      color: theme.colorScheme.primary, width: 2),
                ),
                child: Column(
                  children: [
                    Text(
                      'Your subscription will be renewed on ${_formatDate(endDate)}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Renewal price: ',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.7),
                          ),
                        ),
                        Text(
                          '${widget.creditCost}',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        SvgPicture.asset(
                          'assets/icons/pov_coin.svg',
                          width: 24,
                          height: 24,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '/month',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.7),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: subscriptionProvider.isLoading
                          ? null
                          : () => _handleSubscribe(context, [], subscriptionProvider, paymentsProvider),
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
                                valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white),
                              ),
                            )
                          : Text(
                              "Renew Subscription",
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPriceSection(BuildContext context, List<Promotion> promotions) {
    final theme = Theme.of(context);
    final hasPromotion = promotions.isNotEmpty;
    final hasDiscount =
        hasPromotion && promotions.first.type == PromotionType.discount;
    final hasFreeTrial =
        hasPromotion && promotions.first.type == PromotionType.freeTrial;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (hasDiscount || hasFreeTrial) ...[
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
            Text(
              hasFreeTrial
                  ? '0'
                  : '${(widget.creditCost * (1 - (hasDiscount ? promotions.first.amount / 100 : 0))).round()}',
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
          ],
        ),
        if (hasFreeTrial)
          Text(
            'first ${promotions.first.amount.round()} days free, then ${widget.creditCost}/month',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.primary.withOpacity(0.7),
            ),
            textAlign: TextAlign.center,
          )
        else
          Text(
            '/month',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.primary.withOpacity(0.7),
            ),
            textAlign: TextAlign.center,
          ),
      ],
    );
  }

  Widget _buildBalanceSection(
      BuildContext context, PaymentsProvider paymentsProvider) {
    final theme = Theme.of(context);

    return Row(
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
          child: LocalizedText(
            AppStrings.getMore,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _handleSubscribe(
    BuildContext context,
    List<Promotion> promotions,
    SubscriptionProvider subscriptionProvider,
    PaymentsProvider paymentsProvider,
  ) async {
    final hasPromotion = promotions.isNotEmpty;
    final hasFreeTrial =
        hasPromotion && promotions.first.type == PromotionType.freeTrial;

    if (!hasFreeTrial && paymentsProvider.creditBalance < widget.creditCost) {
      _showInsufficientCreditsDialog(context);
      return;
    }

    try {
      final success = await subscriptionProvider.subscribe(
        widget.creatorId,
        SubscriptionType.paid,
      );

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
        throw Exception('Failed to subscribe');
      }
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  String _formatDate(DateTime date) {
    return "${date.day}/${date.month}/${date.year}";
  }
}
