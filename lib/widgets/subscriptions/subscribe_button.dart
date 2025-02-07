import 'package:flutter/material.dart';
import 'package:pov/providers/SubscriptionProvider.dart';
import 'package:provider/provider.dart';

class SubscribeButton extends StatefulWidget {
  final int creatorId;
  final double subscriptionPrice;

  const SubscribeButton({
    Key? key,
    required this.creatorId,
    required this.subscriptionPrice,
  }) : super(key: key);

  @override
  State<SubscribeButton> createState() => _SubscribeButtonState();
}

class _SubscribeButtonState extends State<SubscribeButton> {
  bool _isCheckingSubscription = true;
  bool _optimisticIsSubscribed = false;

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
      if (mounted) {
        setState(() {
          _optimisticIsSubscribed =
              subscriptionProvider.isSubscribedToCreator(widget.creatorId);
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to check subscription: $error'),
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
        final success =
            await subscriptionProvider.unsubscribe(widget.creatorId);
        if (success && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Successfully unsubscribed'),
              backgroundColor: Theme.of(context).colorScheme.primary,
            ),
          );
        } else if (!success && mounted) {
          // Revert optimistic update on failure
          setState(() {
            _optimisticIsSubscribed = true;
          });
        }
      } else {
        final success = await subscriptionProvider.subscribe(
            widget.creatorId, SubscriptionType.free);

        if (success && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Successfully subscribed to free plan'),
              backgroundColor: Theme.of(context).colorScheme.primary,
            ),
          );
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
      return SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
        ),
      );
    }

    // Use optimistic state instead of actual subscription state
    final displayIsSubscribed = _optimisticIsSubscribed;

    return InkWell(
      onTap: () => _handleSubscribeClick(context),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: displayIsSubscribed ? colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8.0),
          border: Border.all(color: colorScheme.primary),
        ),
        padding: const EdgeInsets.symmetric(
          vertical: 6.0,
          horizontal: 16.0,
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          transitionBuilder: (child, animation) =>
              FadeTransition(opacity: animation, child: child),
          child: displayIsSubscribed
              ? Row(
                  key: const ValueKey('subscribed'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Subscribed',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                )
              : Text(
                  'Subscribe',
                  key: const ValueKey('subscribe'),
                  style: TextStyle(
                    color: colorScheme.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subscriptionProvider = context.watch<SubscriptionProvider>();
    final isSubscribed =
        subscriptionProvider.isSubscribedToCreator(widget.creatorId);

    return SizedBox(
      height: 32,
      child: _buildSubscribeButton(context, isSubscribed),
    );
  }
}
