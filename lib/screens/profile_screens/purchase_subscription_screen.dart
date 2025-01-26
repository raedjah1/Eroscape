import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/providers/SubscriptionProvider.dart';
import 'package:pov/services/stripe_service.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:pov/screens/creator_screens/creator_profile_screen.dart';

class PurchasesAndSubscriptionsScreen extends StatefulWidget {
  const PurchasesAndSubscriptionsScreen({super.key});

  @override
  _PurchasesAndSubscriptionsScreenState createState() =>
      _PurchasesAndSubscriptionsScreenState();
}

class _PurchasesAndSubscriptionsScreenState
    extends State<PurchasesAndSubscriptionsScreen> {
  List<Map<String, dynamic>> _paymentMethods = [];
  bool _isAddingCard = false;
  bool _isLoadingPaymentMethods = true;
  String? _deletingPaymentMethodId;

  @override
  void initState() {
    super.initState();
    _loadPaymentMethods();
    _loadSubscriptions();
  }

  Future<void> _loadPaymentMethods() async {
    setState(() => _isLoadingPaymentMethods = true);
    try {
      final methods = await StripeService.getPaymentMethods();
      setState(() {
        _paymentMethods = methods;
      });
    } finally {
      setState(() => _isLoadingPaymentMethods = false);
    }
  }

  Future<void> _loadSubscriptions() async {
    final subscriptionProvider =
        Provider.of<SubscriptionProvider>(context, listen: false);
    await subscriptionProvider.fetchSubscribedCreators();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profileProvider = Provider.of<ProfileProvider>(context);
    final subscriptionProvider = Provider.of<SubscriptionProvider>(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Purchases & Subscriptions',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontFamily: AppFonts.gilroyBold,
            fontSize: 20,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle(context, 'Payment Methods'),
              _buildPaymentMethodsList(context),
              _buildAddPaymentMethod(context),
              // const SizedBox(height: 24),
              // _buildSectionTitle(context, 'Recent Tips'),
              // _buildRecentTipsList(context, profileProvider),
              const SizedBox(height: 24),
              _buildSectionTitle(context, 'Subscriptions'),
              _buildSubscriptionsList(context, subscriptionProvider)
            ],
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

  Widget _buildPaymentMethodsList(BuildContext context) {
    if (_isLoadingPaymentMethods) {
      return Container(
        height: 100,
        alignment: Alignment.center,
        child: const CircularProgressIndicator(),
      );
    }

    if (_paymentMethods.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        alignment: Alignment.center,
        child: Text(
          'No payment methods added yet',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
            fontFamily: AppFonts.gilroyMedium,
            fontSize: 16,
          ),
        ),
      );
    }

    return Column(
      children: _paymentMethods
          .map((method) => _buildPaymentMethodTile(context, method))
          .toList(),
    );
  }

  Widget _buildPaymentMethodTile(
      BuildContext context, Map<String, dynamic> method) {
    final theme = Theme.of(context);
    final isDefault = method['is_default'];
    final isDeleting = _deletingPaymentMethodId == method['id'];

    return InkWell(
      onTap: isDefault ? null : () => _showSetDefaultDialog(method),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color:
              isDefault ? const Color(0xFF8BC34A) : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.credit_card,
                color: isDefault ? Colors.white : theme.colorScheme.onSurface),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '•••• ${method['last4']}',
                    style: TextStyle(
                      color: isDefault
                          ? Colors.white
                          : theme.colorScheme.onSurface,
                      fontFamily: AppFonts.gilroyMedium,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    isDefault ? 'Default' : 'Tap to set as default',
                    style: TextStyle(
                      color: (isDefault
                              ? Colors.white
                              : theme.colorScheme.onSurface)
                          .withOpacity(0.6),
                      fontFamily: AppFonts.gilroyMedium,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${method['exp_month']}/${method['exp_year']}',
              style: TextStyle(
                color: isDefault ? Colors.white : theme.colorScheme.onSurface,
                fontFamily: AppFonts.gilroyMedium,
                fontSize: 14,
              ),
            ),
            const SizedBox(width: 8),
            isDeleting
                ? SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isDefault ? Colors.white : theme.colorScheme.onSurface,
                      ),
                    ),
                  )
                : IconButton(
                    icon: Icon(Icons.delete_outline,
                        color: isDefault
                            ? Colors.white
                            : theme.colorScheme.onSurface),
                    onPressed: () => _deletePaymentMethod(method['id']),
                  ),
          ],
        ),
      ),
    );
  }

  Future<void> _showSetDefaultDialog(Map<String, dynamic> method) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Set as Default Payment Method',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontFamily: AppFonts.gilroyBold,
            fontSize: 20,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Would you like to set this card (ending in ${method['last4']}) as your default payment method?',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontFamily: AppFonts.gilroyMedium,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'This card will be used for all future payments and subscriptions.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                fontFamily: AppFonts.gilroyMedium,
                fontSize: 14,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontFamily: AppFonts.gilroyMedium,
                fontSize: 16,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8BC34A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            child: const Text(
              'Set as Default',
              style: TextStyle(
                color: Colors.white,
                fontFamily: AppFonts.gilroyMedium,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final result =
            await StripeService.updateDefaultPaymentMethod(method['id']);
        if (result['success']) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Default payment method updated successfully')),
          );
          _loadPaymentMethods(); // Refresh the list to show updated default
        } else {
          throw Exception(result['error']);
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Failed to update default payment method: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _deletePaymentMethod(String paymentMethodId) async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Delete Payment Method',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontFamily: AppFonts.gilroyBold,
            fontSize: 20,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to delete this payment method?',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontFamily: AppFonts.gilroyMedium,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'This action cannot be undone. If this is your default payment method, it will be removed from your account and any active subscriptions.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                fontFamily: AppFonts.gilroyMedium,
                fontSize: 14,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontFamily: AppFonts.gilroyMedium,
                fontSize: 16,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF5252),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            child: const Text(
              'Delete',
              style: TextStyle(
                color: Colors.white,
                fontFamily: AppFonts.gilroyMedium,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _deletingPaymentMethodId = paymentMethodId);

    try {
      final result = await StripeService.deletePaymentMethod(paymentMethodId);
      if (result['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  result['message'] ?? 'Payment method deleted successfully')),
        );
        _loadPaymentMethods(); // Refresh the list
      } else {
        throw Exception(result['error']);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete payment method: ${e.toString()}'),
          backgroundColor: const Color(0xFFFF5252),
        ),
      );
    } finally {
      setState(() => _deletingPaymentMethodId = null);
    }
  }

  Widget _buildAddPaymentMethod(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => _showAddCardBottomSheet(context),
        child: Row(
          children: [
            Icon(Icons.add_card, color: theme.colorScheme.onSurface),
            const SizedBox(width: 16),
            Text(
              'Add Payment Method',
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontFamily: AppFonts.gilroyMedium,
                fontSize: 16,
              ),
            ),
            const Spacer(),
            Icon(Icons.add, color: theme.colorScheme.onSurface),
          ],
        ),
      ),
    );
  }

  void _showAddCardBottomSheet(BuildContext context) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            top: 16,
            left: 16,
            right: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Add Payment Method',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface,
                      fontFamily: AppFonts.gilroyBold,
                      fontSize: 20,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: theme.colorScheme.onSurface),
                    onPressed:
                        _isAddingCard ? null : () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              CardField(
                onCardChanged: (card) {
                  // Handle card changes
                },
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                ),
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: theme.colorScheme.primary,
                      width: 1,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: theme.colorScheme.primary,
                      width: 1,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _isAddingCard
                    ? null
                    : () async {
                        setState(() => _isAddingCard = true);
                        try {
                          await _addCustomPaymentMethod();
                          Navigator.pop(context);
                        } finally {
                          setState(() => _isAddingCard = false);
                        }
                      },
                      
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8BC34A),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                child: _isAddingCard
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Add Card',
                        style: TextStyle(
                          color: Colors.white,
                          fontFamily: AppFonts.gilroyMedium,
                          fontSize: 16,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addCustomPaymentMethod() async {
    try {
      // Create payment method using the card details
      final paymentMethod = await Stripe.instance.createPaymentMethod(
        params: const PaymentMethodParams.card(
          paymentMethodData: PaymentMethodData(),
        ),
      );

      // Add the payment method to your backend
      final addResult = await StripeService.addPaymentMethod(paymentMethod.id);
      if (addResult['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment method added successfully')),
        );
        _loadPaymentMethods();
      } else {
        throw Exception(addResult['error']);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Failed to add payment method: ${e.toString()}')),
      );
    }
  }

  Future<void> _setDefaultPaymentMethod(String paymentMethodId) async {
    final result =
        await StripeService.updateDefaultPaymentMethod(paymentMethodId);
    if (result['success']) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Default payment method updated successfully')),
      );
      _loadPaymentMethods();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'Failed to update default payment method: ${result['error']}')),
      );
    }
  }

  Widget _buildSubscriptionsList(
      BuildContext context, SubscriptionProvider subscriptionProvider) {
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
              backgroundImage: NetworkImage(creator.profilePicUrl ??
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
                  Text(
                    creator.subscriptionPrice == 0
                        ? 'Free Subscription'
                        : '\$${creator.subscriptionPrice.toStringAsFixed(2)} per month',
                    style: TextStyle(
                      color: creator.subscriptionPrice == 0
                          ? theme.colorScheme.primary
                          : const Color(0xFFFFD700),
                      fontFamily: AppFonts.gilroyMedium,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            SizedBox(
              width: 108,
              child: ElevatedButton(
                onPressed: () => _unsubscribe(creator),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF5252),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                ),
                child: const Text(
                  'Unsubscribe',
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: AppFonts.gilroyMedium,
                    fontSize: 14,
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

      // First cancel the subscription through Stripe
      final cancelResult =
          await StripeService.cancelSubscription(creator.subscriptionId!);
      if (!cancelResult['success']) {
        throw Exception(cancelResult['error']);
      }

      // Then update local state
      final result = await subscriptionProvider.unsubscribe(creator.pk);
      if (result) {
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

  Future<void> _subscribe(Creator creator) async {
    try {
      // First ensure we have a payment method
      if (_paymentMethods.isEmpty) {
        final result = await StripeService.createPaymentMethod();
        if (!result['success']) {
          throw Exception(result['error']);
        }
        await _loadPaymentMethods();
      }

      // Create the subscription
      final result = await StripeService.createSubscription(creator.pk);
      if (!result['success']) {
        throw Exception(result['error']);
      }

      // Update local state
      final subscriptionProvider =
          Provider.of<SubscriptionProvider>(context, listen: false);
      await subscriptionProvider.fetchSubscribedCreators();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Successfully subscribed to ${creator.username}')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'Failed to subscribe to ${creator.username}: ${e.toString()}')),
      );
    }
  }

  Widget _buildLoadMoreButton(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: TextButton(
        onPressed: () {
          // TODO: Implement load more functionality
        },
        child: const Text(
          'Load more',
          style: TextStyle(
            color: Color(0xFF8BC34A),
            fontFamily: AppFonts.gilroyMedium,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  Widget _buildRecentTipsList(
      BuildContext context, ProfileProvider profileProvider) {
    // TODO: Implement actual recent tips list
    return _buildRecentTipTile(
        context, 'Mothuso Malunga', '\$10 tip • 2023/05/01 12:33 PM');
  }

  Widget _buildRecentTipTile(
      BuildContext context, String name, String details) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 24,
            backgroundImage:
                AssetImage('assets/images/profile_placeholder.png'),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontFamily: AppFonts.gilroyBold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  details,
                  style: const TextStyle(
                    color: Color(0xFF8BC34A),
                    fontFamily: AppFonts.gilroyMedium,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
