import 'package:flutter/material.dart';
import 'package:pov/providers/SubscriptionProvider.dart';
import 'package:provider/provider.dart';

class SubscribeButton extends StatefulWidget {
  final int creatorId;
  final double subscriptionPrice;

  const SubscribeButton({
    super.key,
    required this.creatorId,
    required this.subscriptionPrice,
  });

  @override
  State<SubscribeButton> createState() => _SubscribeButtonState();
}

class _SubscribeButtonState extends State<SubscribeButton> {
  bool _isCheckingSubscription = true;
  bool _optimisticIsSubscribed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkSubscriptionStatus();
    });
  }

  Future<void> _checkSubscriptionStatus() async {
    if (!mounted) return;
    setState(() => _isCheckingSubscription = true);

    try {
      final subscriptionProvider = context.read<SubscriptionProvider>();
      await subscriptionProvider.checkSubscriptionStatus(widget.creatorId);
      if (mounted) {
        setState(() {
          _optimisticIsSubscribed =
              subscriptionProvider.isSubscribedToCreator(widget.creatorId);
        });
      }
    } catch (error) {
      if (mounted) {
        // Comment out non-critical error message
        // ScaffoldMessenger.of(context).showSnackBar(
        //   SnackBar(
        //     content: Text('Failed to check subscription: $error'),
        //     backgroundColor: Theme.of(context).colorScheme.error,
        //   ),
        // );
      }
    } finally {
      if (mounted) {
        setState(() => _isCheckingSubscription = false);
      }
    }
  }

  Future<void> _handleSubscribeClick(BuildContext context) async {
    final subscriptionProvider = context.read<SubscriptionProvider>();
    final isSubscribed =
        subscriptionProvider.isSubscribedToCreator(widget.creatorId);

    // Optimistically update UI
    setState(() {
      _optimisticIsSubscribed = !isSubscribed;
    });

    try {
      if (isSubscribed) {
        final success = await subscriptionProvider.unsubscribe(widget.creatorId);
        if (success['success'] && mounted) {
          // The lastSubscriptionChangeTime is already updated in the unsubscribe method
          // Comment out success message - UI already shows "Subscribed" button state
          // ScaffoldMessenger.of(context).showSnackBar(
          //   SnackBar(
          //     content: const Text('Successfully unsubscribed'),
          //     backgroundColor: Theme.of(context).colorScheme.primary,
          //   ),
          // );
        } else if (!success['success'] && mounted) {
          // Revert optimistic update on failure
          setState(() {
            _optimisticIsSubscribed = true;
          });
        }
      } else {
        final success = await subscriptionProvider.subscribe(
            widget.creatorId, SubscriptionType.free);
        
        // The lastSubscriptionChangeTime is already updated in the subscribe method
        if (success && mounted) {
          // Comment out success message - UI already shows "Subscribed" button state
          // ScaffoldMessenger.of(context).showSnackBar(
          //   SnackBar(
          //     content: const Text('Successfully subscribed to free plan'),
          //     backgroundColor: Theme.of(context).colorScheme.primary,
          //   ),
          // );
        } else if (!success && mounted) {
          // Revert optimistic update on failure
          setState(() {
            _optimisticIsSubscribed = false;
          });
        }
      }
    } catch (error) {
      // Revert optimistic update on error
      setState(() {
        _optimisticIsSubscribed = isSubscribed;
      });

      if (mounted) {
        // Keep error message as it's important for user feedback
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

  Widget _buildSubscribeButton(BuildContext context, bool isSubscribed) {
    final colorScheme = Theme.of(context).colorScheme;

    if (_isCheckingSubscription) {
      return const SizedBox(
        height: 36,
        child: Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
          ),
        ),
      );
    }

    // Use optimistic state instead of actual subscription state
    final displayIsSubscribed = _optimisticIsSubscribed;

    return ElevatedButton(
      onPressed: () => _handleSubscribeClick(context),
      style: ElevatedButton.styleFrom(
        backgroundColor: displayIsSubscribed ? Colors.grey : colorScheme.primary,
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 6,
        ),
        minimumSize: const Size(0, 36),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            displayIsSubscribed ? Icons.check : Icons.add,
            size: 20,
            color: Colors.white,
          ),
          const SizedBox(width: 8),
          Text(
            displayIsSubscribed ? 'Subscribed' : 'Subscribe',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subscriptionProvider = context.watch<SubscriptionProvider>();
    final isSubscribed =
        subscriptionProvider.isSubscribedToCreator(widget.creatorId);

    return _buildSubscribeButton(context, isSubscribed);
  }
}
