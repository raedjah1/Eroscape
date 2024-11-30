import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/providers/SubscriptionProvider.dart';
import 'package:pov/services/stripe_service.dart';

class PurchasesAndSubscriptionsScreen extends StatefulWidget {
  const PurchasesAndSubscriptionsScreen({super.key});

  @override
  _PurchasesAndSubscriptionsScreenState createState() =>
      _PurchasesAndSubscriptionsScreenState();
}

class _PurchasesAndSubscriptionsScreenState
    extends State<PurchasesAndSubscriptionsScreen> {
  List<Map<String, dynamic>> _paymentMethods = [];

  @override
  void initState() {
    super.initState();
    _loadPaymentMethods();
    _loadSubscriptions();
  }

  Future<void> _loadPaymentMethods() async {
    final methods = await StripeService.getPaymentMethods();
    setState(() {
      _paymentMethods = methods;
    });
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
    return Column(
      children: _paymentMethods
          .map((method) => _buildPaymentMethodTile(context, method))
          .toList(),
    );
  }

  Widget _buildPaymentMethodTile(
      BuildContext context, Map<String, dynamic> method) {
    final theme = Theme.of(context);
    final isDefault =
        method == _paymentMethods.first; // Assuming the first one is default

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDefault ? const Color(0xFF8BC34A) : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.credit_card,
              color: isDefault ? Colors.white : theme.colorScheme.onSurface),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              '•••• ${method['last4']}',
              style: TextStyle(
                color: isDefault ? Colors.white : theme.colorScheme.onSurface,
                fontFamily: AppFonts.gilroyMedium,
                fontSize: 16,
              ),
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
          IconButton(
            icon: Icon(Icons.star,
                color: isDefault ? Colors.white : theme.colorScheme.onSurface),
            onPressed: () => _setDefaultPaymentMethod(method['id']),
          ),
        ],
      ),
    );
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
        onTap: _addPaymentMethod,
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

  Future<void> _addPaymentMethod() async {
    final result = await StripeService.createPaymentMethod();
    if (result['success']) {
      final addResult =
          await StripeService.addPaymentMethod(result['paymentMethod'].id);
      if (addResult['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment method added successfully')),
        );
        _loadPaymentMethods();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text('Failed to add payment method: ${addResult['error']}')),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text('Failed to create payment method: ${result['error']}')),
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
    return Column(
      children: subscriptionProvider.subscribedCreators
          .map((creator) => _buildSubscriptionTile(context, creator))
          .toList(),
    );
  }

  Widget _buildSubscriptionTile(BuildContext context, Creator creator) {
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
                Text(
                  creator.username!,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontFamily: AppFonts.gilroyBold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  '\$${creator.subscriptionPrice.toStringAsFixed(2)} per month',
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontFamily: AppFonts.gilroyMedium,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => _unsubscribe(creator),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF5252),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
        ],
      ),
    );
  }

  Future<void> _unsubscribe(Creator creator) async {
    final subscriptionProvider =
        Provider.of<SubscriptionProvider>(context, listen: false);
    final result = await subscriptionProvider.unsubscribe(creator.pk);
    if (result) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text('Successfully unsubscribed from ${creator.username}')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Failed to unsubscribe from ${creator.username}')),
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
