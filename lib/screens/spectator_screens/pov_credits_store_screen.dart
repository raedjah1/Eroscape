import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:pov/providers/PaymentsProvider.dart';
import 'package:pov/widgets/subscriptions/credit_subscription_tier_card.dart';
import 'package:pov/widgets/subscriptions/credit_top_up_card.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

class POVCreditsStoreScreen extends StatefulWidget {
  const POVCreditsStoreScreen({super.key});

  @override
  State<POVCreditsStoreScreen> createState() => _POVCreditsStoreScreenState();
}

class _POVCreditsStoreScreenState extends State<POVCreditsStoreScreen> {
  List<Package> _subscriptionPackages = [];
  List<Package> _topUpPackages = [];
  bool _isLoading = true;
  String? _error;
  int? _selectedTopUpIndex;

  @override
  void initState() {
    super.initState();
    _loadOfferings();
  }

  Future<void> _loadOfferings() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      debugPrint('Fetching offerings from RevenueCat...');
      final offerings = await Purchases.getOfferings();
      
      debugPrint('Current offering: ${offerings.current?.identifier}');
      debugPrint('Available offerings: ${offerings.all.keys.join(', ')}');
      
      if (offerings.current == null) {
        throw PlatformException(
          code: 'NO_OFFERINGS',
          message: 'No offerings available. Please check RevenueCat dashboard configuration.',
        );
      }

      final availablePackages = offerings.current!.availablePackages;
      debugPrint('Available packages: ${availablePackages.length}');
      debugPrint('Package IDs: ${availablePackages.map((p) => p.identifier).join(', ')}');
      
      setState(() {
        _subscriptionPackages = availablePackages
            .where((p) => p.packageType == PackageType.monthly)
            .toList();
        _topUpPackages = availablePackages
            .where((p) => p.packageType == PackageType.lifetime)
            .toList();
            
        debugPrint('Subscription packages: ${_subscriptionPackages.length}');
        debugPrint('Top-up packages: ${_topUpPackages.length}');
      });
    } catch (e) {
      debugPrint('Error loading offerings: $e');
      setState(() {
        _error = 'Failed to load products. Please check your internet connection and try again.\n\nDebug info: ${e.toString()}';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _handleSubscriptionPurchase(Package package) async {
    try {
      final paymentsProvider = Provider.of<PaymentsProvider>(context, listen: false);
      
      // Show confirmation dialog for upgrade/downgrade if needed
      if (paymentsProvider.currentSubscriptionTier != null) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Change Subscription'),
            content: const Text(
              'Changing your subscription will take effect at the end of your current billing period. Continue?'
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Continue'),
              ),
            ],
          ),
        );
        
        if (confirmed != true) return;
      }

      final success = await paymentsProvider.purchasePackage(package);
      
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Subscription updated successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _handleTopUpPurchase(Package package) async {
    try {
      final paymentsProvider = Provider.of<PaymentsProvider>(context, listen: false);
      final success = await paymentsProvider.purchasePackage(package);
      
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Credits added successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _restorePurchases() async {
    try {
      final paymentsProvider = Provider.of<PaymentsProvider>(context, listen: false);
      final success = await paymentsProvider.restorePurchases();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success ? 'Purchases restored successfully' : 'No purchases to restore'
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final paymentsProvider = context.watch<PaymentsProvider>();

    // Define placeholder subscription packages
    final placeholderSubscriptions = [
      {'name': 'Basic', 'credits': 100, 'price': 4.99},
      {'name': 'Premium', 'credits': 300, 'price': 9.99},
      {'name': 'Pro', 'credits': 1000, 'price': 24.99},
    ];

    // Define placeholder top-up packages
    final placeholderTopUps = [
      {'credits': 50, 'price': 2.99},
      {'credits': 100, 'price': 4.99},
      {'credits': 200, 'price': 8.99},
      {'credits': 500, 'price': 19.99},
      {'credits': 1000, 'price': 34.99},
      {'credits': 2000, 'price': 59.99},
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('POV Credits', textAlign: TextAlign.start,),
        centerTitle: false,
        backgroundColor: theme.colorScheme.surface,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_error != null)
                    Container(
                      padding: const EdgeInsets.all(8),
                      margin: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.errorContainer.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: theme.colorScheme.error.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline, color: theme.colorScheme.error),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Unable to load store products. Prices shown may not be accurate.',
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                          ),
                          TextButton(
                            onPressed: _loadOfferings,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  Container(
                    padding: const EdgeInsets.all(16),
                    margin: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 8),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: theme.colorScheme.outline),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Current Balance:',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(width: 8),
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
                  ),
                  Center(
                    child: TextButton(
                      onPressed: _restorePurchases,
                      child: Text('Restore Purchases', style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Monthly Subscriptions',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 220,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      itemCount: _error != null ? placeholderSubscriptions.length : _subscriptionPackages.length,
                      itemBuilder: (context, index) {
                        if (_error != null) {
                          final placeholder = placeholderSubscriptions[index];
                          return CreditSubscriptionTierCard(
                            tierName: placeholder['name'] as String,
                            credits: placeholder['credits'] as int,
                            price: placeholder['price'] as double,
                            isCurrentTier: false,
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Store is currently unavailable. Please try again later.')),
                              );
                            },
                          );
                        }
                        final package = _subscriptionPackages[index];
                        return CreditSubscriptionTierCard(
                          tierName: package.storeProduct.title,
                          credits: 100 * (index + 1),
                          price: package.storeProduct.price,
                          isCurrentTier: paymentsProvider.currentSubscriptionTier == package.identifier,
                          onTap: () => _handleSubscriptionPurchase(package),
                        );
                      },
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Note: Top-ups are not carried over to the next billing cycle. Your balance resets to your monthly subscription amount.',
                      style: TextStyle(
                        color: Colors.grey,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'One-time Top Up',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  GridView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 1.2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: _error != null ? placeholderTopUps.length : _topUpPackages.length,
                    itemBuilder: (context, index) {
                      if (_error != null) {
                        final placeholder = placeholderTopUps[index];
                        return CreditTopUpCard(
                          credits: placeholder['credits'] as int,
                          price: placeholder['price'] as double,
                          isSelected: false,
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Store is currently unavailable. Please try again later.')),
                            );
                          },
                        );
                      }
                      final package = _topUpPackages[index];
                      return CreditTopUpCard(
                        credits: 50 * (index + 1),
                        price: package.storeProduct.price,
                        isSelected: _selectedTopUpIndex == index,
                        onTap: () {
                          setState(() => _selectedTopUpIndex = index);
                          _handleTopUpPurchase(package);
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }
}
