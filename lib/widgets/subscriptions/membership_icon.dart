import 'package:flutter/material.dart';
import 'package:pov/providers/SubscriptionProvider.dart';
import 'package:pov/widgets/bottomsheets/subscribtionbottomsheet.dart';
import 'package:provider/provider.dart';

class MembershipIcon extends StatefulWidget {
  final int creatorId;
  final double subscriptionPrice;

  const MembershipIcon({
    Key? key,
    required this.creatorId,
    required this.subscriptionPrice,
  }) : super(key: key);

  @override
  State<MembershipIcon> createState() => _MembershipIconState();
}

class _MembershipIconState extends State<MembershipIcon> {
  bool _isCheckingSubscription = true;

  @override
  void initState() {
    super.initState();
    _checkSubscriptionStatus();
  }

  Future<void> _checkSubscriptionStatus() async {
    if (!mounted) return;
    setState(() => _isCheckingSubscription = true);

    try {
      final subscriptionProvider = context.read<SubscriptionProvider>();
      await subscriptionProvider.checkSubscriptionStatus(widget.creatorId);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to check membership: $error'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCheckingSubscription = false);
      }
    }
  }

  Future<void> _handleMembershipClick(BuildContext context) async {
    try {
      final subscriptionProvider = context.read<SubscriptionProvider>();
      final subscriptionType =
          subscriptionProvider.getSubscriptionType(widget.creatorId);
      final isSubscribed =
          subscriptionProvider.isSubscribedToCreator(widget.creatorId);

      // Only handle paid subscriptions
      if (subscriptionType == SubscriptionType.paid && isSubscribed) {
        final shouldUnsubscribe = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Unsubscribe?'),
            content: const Text(
                'Are you sure you want to unsubscribe from the premium plan?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Unsubscribe'),
              ),
            ],
          ),
        );

        if (shouldUnsubscribe ?? false) {
          final success =
              await subscriptionProvider.unsubscribe(widget.creatorId);
          if (success['success'] && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content:
                    const Text('Successfully unsubscribed from premium plan'),
                backgroundColor: Theme.of(context).colorScheme.primary,
              ),
            );
          }
        }
      } else if (!isSubscribed || subscriptionType == SubscriptionType.free) {
        final paymentResult = await showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => SubscriptionBottomSheet(
            creditCost: widget.subscriptionPrice.toInt(),
            creatorId: widget.creatorId,
          ),
        );

        if (paymentResult == true && mounted) {
          final success = await subscriptionProvider.subscribe(
              widget.creatorId, SubscriptionType.paid);

          if (success && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('Successfully subscribed to premium plan'),
                backgroundColor: Theme.of(context).colorScheme.primary,
              ),
            );
          }
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Error: ${error.toString().replaceAll("Exception: ", "")}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final subscriptionProvider = context.watch<SubscriptionProvider>();
    final subscriptionType =
        subscriptionProvider.getSubscriptionType(widget.creatorId);
    final isPaidMember = subscriptionType == SubscriptionType.paid;
    final colorScheme = Theme.of(context).colorScheme;

    if (_isCheckingSubscription) {
      return SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
        ),
      );
    }

    // Use a "premium" style icon if paid, otherwise an "outlined" version
    final iconData = isPaidMember
        ? Icons.workspace_premium
        : Icons.workspace_premium_outlined;

    return IconButton(
      onPressed: () => _handleMembershipClick(context),
      tooltip:
          isPaidMember ? 'Premium Membership Active' : 'Upgrade to Premium',
      style: IconButton.styleFrom(
        // Minimal padding to let the gradient circle be the main shape
        padding: EdgeInsets.zero,
        minimumSize: const Size(48, 48),
        // If you prefer a default background behind everything, uncomment below:
        // backgroundColor: colorScheme.surface,
      ),
      icon: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: isPaidMember
              // Premium: a bold gradient from primary to secondary
              ? LinearGradient(
                  colors: [
                    colorScheme.primary,
                    colorScheme.secondary,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              // Free: a subtle gradient with primary color touches
              : LinearGradient(
                  colors: [
                    colorScheme.primary.withOpacity(0.15),
                    colorScheme.primary.withOpacity(0.05),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
          boxShadow: [
            BoxShadow(
              color: colorScheme.shadow.withOpacity(0.3),
              blurRadius: 4.0,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(
          iconData,
          size: 22,
          // For premium: white icon stands out well on the bold gradient
          // For free: use primary to keep the brand color visible
          color: isPaidMember ? colorScheme.onPrimary : colorScheme.primary,
        ),
      ),
    );
  }
}
