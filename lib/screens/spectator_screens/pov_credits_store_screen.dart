import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:pov/providers/PaymentsProvider.dart';
import 'package:pov/widgets/subscriptions/credit_subscription_tier_card.dart';
import 'package:pov/widgets/subscriptions/credit_top_up_card.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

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

  @override
  void initState() {
    super.initState();
    // Defer the RevenueCat sync to after the first build completes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncRevenueCatIdAndLoadOfferings();
    });
  }

  Future<void> _syncRevenueCatIdAndLoadOfferings() async {
    // First sync the RevenueCat user ID with backend
    final paymentsProvider = Provider.of<PaymentsProvider>(context, listen: false);
    bool syncFailed = false;
    bool isAnonymousUser = false;
    
    try {
      final syncSuccess = await paymentsProvider.syncRevenueCatUserId();
      if (!syncSuccess) {
        syncFailed = true;
        debugPrint('RevenueCat user ID sync returned failure');
      }
      
      // Check if using anonymous ID
      final appUserId = await Purchases.appUserID;
      isAnonymousUser = appUserId.startsWith('\$RCAnonymousID:');
      if (isAnonymousUser) {
        debugPrint('Warning: Using anonymous RevenueCat ID: $appUserId');
      }
    } catch (e) {
      syncFailed = true;
      debugPrint('Error syncing RevenueCat user ID: $e');
    }
    
    // Load offerings after sync attempt
    await _loadOfferings();
    
    // Show warning if sync failed or using anonymous ID
    if ((syncFailed || isAnonymousUser) && mounted) {
      String message = syncFailed 
          ? 'Account synchronization failed. Purchases may not work properly. Please try again later.'
          : 'You\'re not properly logged in. Purchases may not be linked to your account. Please log out and log in again.';
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 5),
          action: isAnonymousUser ? SnackBarAction(
            label: 'Ignore',
            onPressed: () {},
          ) : null,
        ),
      );
    }
  }

  Future<void> _loadOfferings() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      debugPrint('Fetching offerings from RevenueCat...');
      final offerings = await Purchases.getOfferings();

      debugPrint('Offerings: $offerings');
      debugPrint('Current offering: ${offerings.current?.identifier}');
      debugPrint('Available offerings: ${offerings.all.keys.join(', ')}');
      
      if (offerings.all.isEmpty) {
        throw PlatformException(
          code: 'NO_OFFERINGS',
          message: 'No offerings available. Please check RevenueCat dashboard configuration.',
        );
      }

      // Collect all subscription packages from all offerings
      final allSubscriptionPackages = <Package>[];
      final allTopUpPackages = <Package>[];
      
      // Iterate through all offerings to collect packages
      offerings.all.forEach((offeringId, offering) {
        debugPrint('Processing offering: $offeringId with ${offering.availablePackages.length} packages');
        
        for (final package in offering.availablePackages) {
          debugPrint('Package: ${package.identifier}, Type: ${package.packageType}, Product: ${package.storeProduct.identifier}');
          
          if (package.packageType == PackageType.monthly) {
            // Avoid duplicates by checking product identifier
            if (!allSubscriptionPackages.any((p) => p.storeProduct.identifier == package.storeProduct.identifier)) {
              allSubscriptionPackages.add(package);
            }
          } else if (package.packageType == PackageType.lifetime) {
            if (!allTopUpPackages.any((p) => p.storeProduct.identifier == package.storeProduct.identifier)) {
              allTopUpPackages.add(package);
            }
          }
        }
      });
      
      debugPrint('Total subscription packages found: ${allSubscriptionPackages.length}');
      debugPrint('Total top-up packages found: ${allTopUpPackages.length}');
      
      setState(() {
        _subscriptionPackages = allSubscriptionPackages;
        _topUpPackages = allTopUpPackages;
      });
      
      // Check for pending downgrades after loading offerings
      final paymentsProvider = Provider.of<PaymentsProvider>(context, listen: false);
      await paymentsProvider.refreshPurchaserInfo();
      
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

  // Helper method to poll for credit balance updates
  Future<bool> _pollForBalanceUpdate(PaymentsProvider paymentsProvider, int initialBalance) async {
    // Maximum polling time: 60 seconds
    const maxAttempts = 12; // 12 attempts * 5 seconds = 60 seconds
    var attempts = 0;
    
    // Store initial balances
    final initialRegularBalance = initialBalance;
    final initialTopupBalance = paymentsProvider.topupBalance;
    
    while (attempts < maxAttempts) {
      await Future.delayed(const Duration(seconds: 5));
      
      // Refresh credit balance
      await paymentsProvider.refreshCreditBalance();
      
      // Check if either regular or top-up balance has changed
      if (paymentsProvider.creditBalance != initialRegularBalance || 
          paymentsProvider.topupBalance != initialTopupBalance) {
        return true; // Balance updated (changed) successfully
      }
      
      attempts++;
    }
    
    return false; // Timeout - balance not updated
  }

  // Show contact support dialog when balance update times out
  void _showBalanceUpdateFailureDialog() {
    if (!mounted) return;
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Balance Update Delay'),
        content: const Text(
          'Your purchase was successful, but your credit balance has not been updated yet. '
          'This could be due to a temporary delay. Please wait a few minutes and check again, '
          'or contact support if the issue persists.'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSubscriptionPurchase(Package package) async {
    final paymentsProvider = Provider.of<PaymentsProvider>(context, listen: false);
    bool dialogOpen = false;
    bool isDowngrade = false;
    
    try {
      // Check if this is a renewal of a cancelled subscription
      final isRenewal = paymentsProvider.currentSubscriptionTier == package.storeProduct.identifier && 
                       !paymentsProvider.willRenew;
      
      // Show confirmation dialog for upgrade/downgrade if needed
      if (paymentsProvider.currentSubscriptionTier != null && !isRenewal) {
        // Determine if this is an upgrade or downgrade based on credit amounts
        final newPackageCredits = _extractCreditsFromPackage(package);
        final currentTierCredits = paymentsProvider.currentTierCreditsPerMonth ?? 0;
        
        // Debug prints to help diagnose the issue
        debugPrint('Current subscription: ${paymentsProvider.currentSubscriptionTier}');
        debugPrint('Current credits: $currentTierCredits');
        debugPrint('New package: ${package.storeProduct.identifier}');
        debugPrint('New credits: $newPackageCredits');
        
        // Compare the credit amounts to determine if it's an upgrade or downgrade
        final isUpgrade = newPackageCredits > currentTierCredits;
        isDowngrade = newPackageCredits < currentTierCredits;
        
        // Get next billing date if available
        String nextBillingDateText = '';
        if (paymentsProvider.customerInfo?.latestExpirationDate != null) {
          // Parse the string date into a DateTime object
          final expirationDate = DateTime.parse(paymentsProvider.customerInfo!.latestExpirationDate!);
          nextBillingDateText = ' (${expirationDate.year}-${expirationDate.month.toString().padLeft(2, '0')}-${expirationDate.day.toString().padLeft(2, '0')})';
        }
        
        final title = isUpgrade ? 'Upgrade Subscription' : 'Downgrade Subscription';
        final content = isUpgrade 
            ? 'You will be charged immediately for the difference and receive additional credits right away. Continue?'
            : 'Your subscription will change at the end of your current billing period${nextBillingDateText}. You will keep your current credits until then. Continue?';
        
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(content),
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

      // For downgrades, we don't need to check balance updates as they happen at the end of the billing cycle
      // For renewals, no balance update is expected either - we're just changing the renewal status
      // For upgrades and new subscriptions, we should monitor balance changes
      final initialBalance = paymentsProvider.creditBalance;
      bool shouldCheckBalanceUpdate = !isDowngrade && !isRenewal;
      
      // Show loading dialog before purchase attempt
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const AlertDialog(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Processing your purchase...'),
              ],
            ),
          ),
        );
        dialogOpen = true;
      }
      
      final result = await paymentsProvider.purchasePackage(package);
      
      if (!result['success']) {
        // Purchase was not successful, close dialog and return
        if (mounted && dialogOpen) {
          Navigator.pop(context); // Close dialog
          dialogOpen = false;
          
          // Show appropriate error message based on error type
          String errorMessage;
          switch (result['error_type']) {
            case 'sync_failed':
              errorMessage = 'Unable to complete purchase. Account synchronization failed. Please try again later or contact support.';
              break;
            case 'user_cancelled':
              errorMessage = 'Purchase was cancelled.';
              break;
            case 'purchase_failed':
            default:
              errorMessage = 'Unable to complete purchase. ${result['message']}';
              break;
          }
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              duration: const Duration(seconds: 5),
            ),
          );
        }
        return;
      }
      
      // Purchase was successful, update subscription status
      await paymentsProvider.refreshPurchaserInfo();
      
      // Only poll for balance updates for upgrades and new subscriptions, not for downgrades or renewals
      bool balanceUpdated = true;
      if (shouldCheckBalanceUpdate) {
        balanceUpdated = await _pollForBalanceUpdate(paymentsProvider, initialBalance);
      }
      
      // Close the loading dialog if it's still open
      if (mounted && dialogOpen) {
        Navigator.pop(context);
        dialogOpen = false;
      }
      
      if (balanceUpdated && mounted) {
        // Balance updated successfully or it's a downgrade or renewal
        String message;
        if (isDowngrade) {
          message = 'Subscription downgrade scheduled for the end of your billing period';
        } else if (isRenewal) {
          message = 'Subscription renewed successfully';
        } else {
          message = 'Subscription updated successfully';
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      } else if (mounted) {
        // Balance not updated within timeout (only possible for upgrades)
        _showBalanceUpdateFailureDialog();
      }
    } catch (e) {
      // Close dialog in case of error
      if (mounted && dialogOpen) {
        Navigator.pop(context);
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _handleTopUpPurchase(Package package) async {
    final paymentsProvider = Provider.of<PaymentsProvider>(context, listen: false);
    bool dialogOpen = false;
    
    // Check if user already has an active top-up balance
    if (paymentsProvider.topupBalance > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You already have an active top-up balance. Use it before purchasing more.')),
      );
      return;
    }
    
    try {
      // Store initial balance for comparison
      final initialBalance = paymentsProvider.creditBalance;
      
      // Show loading dialog before purchase attempt
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const AlertDialog(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Processing your purchase...'),
              ],
            ),
          ),
        );
        dialogOpen = true;
      }
      
      final result = await paymentsProvider.purchasePackage(package);
      
      if (!result['success']) {
        // Purchase was not successful, close dialog and return
        if (mounted && dialogOpen) {
          Navigator.pop(context); // Close dialog
          dialogOpen = false;
          
          // Show appropriate error message based on error type
          String errorMessage;
          switch (result['error_type']) {
            case 'sync_failed':
              errorMessage = 'Unable to complete purchase. Account synchronization failed. Please try again later or contact support.';
              break;
            case 'user_cancelled':
              errorMessage = 'Purchase was cancelled.';
              break;
            case 'purchase_failed':
            default:
              errorMessage = 'Unable to complete purchase. ${result['message']}';
              break;
          }
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              duration: const Duration(seconds: 5),
            ),
          );
        }
        return;
      }
      
      // Poll for balance update
      final balanceUpdated = await _pollForBalanceUpdate(paymentsProvider, initialBalance);
      
      // Close the loading dialog if it's still open
      if (mounted && dialogOpen) {
        Navigator.pop(context);
        dialogOpen = false;
      }
      
      if (balanceUpdated && mounted) {
        // Balance updated successfully
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Credit balance updated successfully')),
        );
      } else if (mounted) {
        // Balance not updated within timeout
        _showBalanceUpdateFailureDialog();
      }
    } catch (e) {
      // Close dialog in case of error
      if (mounted && dialogOpen) {
        Navigator.pop(context);
      }
      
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
      final result = await paymentsProvider.restorePurchases();
      
      if (result['success'] && mounted) {
        // Refresh the UI to highlight current subscription tier
        setState(() {});
      }
      
      if (mounted) {
        String message = result['success']
            ? 'Purchases restored successfully'
            : result['error_type'] == 'restore_failed'
                ? 'Failed to restore purchases: ${result['message']}'
                : 'No purchases to restore';
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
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
  
  Future<void> _handleCancelSubscription() async {
    final paymentsProvider = Provider.of<PaymentsProvider>(context, listen: false);
    
    // Confirm cancellation
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Subscription'),
        content: const Text(
          'You will be redirected to the App Store to manage your subscription. '
          'To cancel, select "Cancel Subscription" in the App Store.\n\n'
          'Would you like to proceed to the App Store?'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No, Keep Subscription'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Yes, Continue'),
          ),
        ],
      ),
    );
    
    if (confirmed != true) return;
    
    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Processing your request...'),
            ],
          ),
        ),
      );
      
      final result = await paymentsProvider.cancelSubscription();
      
      // Close the loading dialog
      if (mounted) {
        Navigator.pop(context);
      }
      
      if (result['success'] && result['requires_store_management'] == true) {
        // Launch URL if available
        final managementUrl = result['management_url'];
        if (managementUrl != null && managementUrl.isNotEmpty) {
          try {
            final Uri uri = Uri.parse(managementUrl);
            if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Could not open App Store. Please manage your subscription manually.')),
                );
              }
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Error opening App Store: $e')),
              );
            }
          }
        }
      } else if (!result['success']) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(result['message'])),
          );
        }
      }
    } catch (e) {
      // Close dialog in case of error
      if (mounted) {
        Navigator.pop(context);
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }
  
  Future<void> _handleRenewSubscription() async {
    final paymentsProvider = Provider.of<PaymentsProvider>(context, listen: false);
    
    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Processing your request...'),
            ],
          ),
        ),
      );
      
      final result = await paymentsProvider.renewSubscription();
      
      // Close the loading dialog
      if (mounted) {
        Navigator.pop(context);
      }
      
      if (result['success']) {
        // If renewal requires repurchase, guide the user
        if (result['requires_repurchase'] == true) {
          if (mounted) {
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Reactivate Subscription'),
                content: const Text(
                  'To reactivate your subscription, please tap on your current subscription package.'
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ],
              ),
            );
          }
        } else {
          // Refresh UI immediately
          setState(() {});
        }
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'])),
        );
      }
    } catch (e) {
      // Close dialog in case of error
      if (mounted) {
        Navigator.pop(context);
      }
      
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

    // Get the expiration date for the current subscription
    DateTime? subscriptionExpirationDate;
    if (paymentsProvider.customerInfo?.latestExpirationDate != null) {
      subscriptionExpirationDate = DateTime.parse(paymentsProvider.customerInfo!.latestExpirationDate!);
    }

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
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: _restorePurchases,
                          child: Text('Restore Purchases', style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),),
                        ),
                        // Show cancel subscription button when user has an active subscription that will renew
                        if (paymentsProvider.currentSubscriptionTier != null && paymentsProvider.willRenew)
                          TextButton(
                            onPressed: _handleCancelSubscription,
                            child: Text('Cancel Subscription', style: theme.textTheme.bodyLarge?.copyWith(
                              color: theme.colorScheme.error,
                              fontWeight: FontWeight.bold,
                            ),),
                          ),
                        // Show renew subscription button when user has an active subscription that will not renew
                        if (paymentsProvider.currentSubscriptionTier != null && !paymentsProvider.willRenew)
                          TextButton(
                            onPressed: _handleRenewSubscription,
                            child: Text('Renew Subscription', style: theme.textTheme.bodyLarge?.copyWith(
                              color: theme.colorScheme.tertiary,
                              fontWeight: FontWeight.bold,
                            ),),
                          ),
                      ],
                    ),
                  ),
                  
                  // Top-up balance section
                  if (paymentsProvider.topupBalance > 0)
                    Container(
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 8),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondaryContainer.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: theme.colorScheme.outline),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Top-up Balance:',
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
                                paymentsProvider.topupBalance.toString(),
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.tertiary,
                                ),
                              ),
                            ],
                          ),
                          if (paymentsProvider.topupExpiryDate != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                'Expires on: ${paymentsProvider.topupExpiryDate!.year}-' +
                                '${paymentsProvider.topupExpiryDate!.month.toString().padLeft(2, '0')}-' +
                                '${paymentsProvider.topupExpiryDate!.day.toString().padLeft(2, '0')}',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                        ],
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
                        
                        // Extract credit amount from product title or description
                        final title = package.storeProduct.title;
                        final description = package.storeProduct.description;
                        
                        // Parse credit amount - look for a number followed by "Credit" in title or description
                        int credits = 0;
                        
                        RegExp creditRegex = RegExp(r'(\d+)\s*Credit');
                        Match? titleMatch = creditRegex.firstMatch(title);
                        Match? descMatch = creditRegex.firstMatch(description);
                        
                        if (titleMatch != null && titleMatch.groupCount >= 1) {
                          credits = int.parse(titleMatch.group(1) ?? '0');
                        } else if (descMatch != null && descMatch.groupCount >= 1) {
                          credits = int.parse(descMatch.group(1) ?? '0');
                        } else {
                          // Fallback to index-based credits if no match found
                          credits = 100 * (index + 1);
                        }
                        
                        // Check if this package is a pending downgrade (future tier)
                        bool isPendingDowngrade = false;
                        if (paymentsProvider.hasPendingDowngrade) {
                          // Compare credit amounts with the pending credits per month from the backend
                          if (paymentsProvider.pendingCreditsPerMonth != null && 
                              credits == paymentsProvider.pendingCreditsPerMonth) {
                            isPendingDowngrade = true;
                            print('Found pending downgrade tier: $credits credits');
                          }
                        }
                        
                        return CreditSubscriptionTierCard(
                          tierName: title,
                          credits: credits,
                          price: package.storeProduct.price,
                          isCurrentTier: paymentsProvider.currentSubscriptionTier == package.storeProduct.identifier,
                          isPendingDowngrade: isPendingDowngrade,
                          pendingChangeDate: isPendingDowngrade ? paymentsProvider.pendingChangeDate : 
                                            (paymentsProvider.currentSubscriptionTier == package.storeProduct.identifier) ? 
                                            subscriptionExpirationDate : null,
                          willRenew: paymentsProvider.currentSubscriptionTier == package.storeProduct.identifier ? 
                                    paymentsProvider.willRenew : true,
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
                  
                  // Show explanatory note when topup balance is active
                  if (paymentsProvider.topupBalance > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      margin: const EdgeInsets.only(bottom: 8, left: 16, right: 16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: theme.colorScheme.error.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, color: theme.colorScheme.error, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'You already have an active top-up balance. Additional top-ups can only be purchased after your current top-up is used or expires.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.error,
                              ),
                            ),
                          ),
                        ],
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
                      // Check if top-up balance is greater than 0
                      final hasActiveTopUp = paymentsProvider.topupBalance > 0;
                      
                      if (_error != null) {
                        final placeholder = placeholderTopUps[index];
                        return CreditTopUpCard(
                          credits: placeholder['credits'] as int,
                          price: placeholder['price'] as double,
                          isSelected: false,
                          isDisabled: hasActiveTopUp,
                          onTap: () {
                            if (hasActiveTopUp) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('You already have an active top-up balance. Use it before purchasing more.')),
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Store is currently unavailable. Please try again later.')),
                              );
                            }
                          },
                        );
                      }
                      final package = _topUpPackages[index];
                      
                      // Extract credit amount from product title or description
                      final title = package.storeProduct.title;
                      final description = package.storeProduct.description;
                      
                      // Parse credit amount - look for a number followed by "Credit" in title or description
                      int credits = 0;
                      
                      RegExp creditRegex = RegExp(r'(\d+)\s*Credit');
                      Match? titleMatch = creditRegex.firstMatch(title);
                      Match? descMatch = creditRegex.firstMatch(description);
                      
                      if (titleMatch != null && titleMatch.groupCount >= 1) {
                        credits = int.parse(titleMatch.group(1) ?? '0');
                      } else if (descMatch != null && descMatch.groupCount >= 1) {
                        credits = int.parse(descMatch.group(1) ?? '0');
                      } else {
                        // Fallback to index-based credits if no match found
                        credits = 50 * (index + 1);
                      }
                      
                      return CreditTopUpCard(
                        credits: credits,
                        price: package.storeProduct.price,
                        isSelected: false,
                        isDisabled: hasActiveTopUp,
                        onTap: () {
                          if (hasActiveTopUp) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('You already have an active top-up balance. Use it before purchasing more.')),
                            );
                          } else {
                            _handleTopUpPurchase(package);
                          }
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

  // Helper method to extract credit amount from a package
  int _extractCreditsFromPackage(Package package) {
    // Extract credit amount from product title or description
    final title = package.storeProduct.title;
    final description = package.storeProduct.description;
    
    // Parse credit amount - look for a number followed by "Credit" in title or description
    RegExp creditRegex = RegExp(r'(\d+)\s*Credit');
    Match? titleMatch = creditRegex.firstMatch(title);
    Match? descMatch = creditRegex.firstMatch(description);
    
    if (titleMatch != null && titleMatch.groupCount >= 1) {
      return int.parse(titleMatch.group(1) ?? '0');
    } else if (descMatch != null && descMatch.groupCount >= 1) {
      return int.parse(descMatch.group(1) ?? '0');
    }
    
    // Default fallback if no match found
    return 0;
  }
}
