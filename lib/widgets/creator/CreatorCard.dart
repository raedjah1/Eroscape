import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/screens/creator_screens/creator_profile_screen.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/SubscriptionProvider.dart';
import 'package:pov/widgets/bottomsheets/subscribtionbottomsheet.dart';

class CreatorCard extends StatefulWidget {
  final Creator creator;
  final VoidCallback onSubscribe;

  const CreatorCard({
    super.key,
    required this.creator,
    required this.onSubscribe,
  });

  @override
  State<CreatorCard> createState() => _CreatorCardState();
}

class _CreatorCardState extends State<CreatorCard> {
  bool _isLoading = false;
  bool _isCheckingSubscription = true;

  @override
  void initState() {
    super.initState();
    _checkSubscriptionStatus();
  }

  String formatSubscribers(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}k';
    } else {
      return count.toString();
    }
  }

  Future<void> _checkSubscriptionStatus() async {
    if (!mounted) return;

    setState(() {
      _isCheckingSubscription = true;
    });

    try {
      final subscriptionProvider = context.read<SubscriptionProvider>();
      if (subscriptionProvider == null) {
        throw Exception('SubscriptionProvider not found');
      }

      await subscriptionProvider.checkSubscriptionStatus(widget.creator.pk);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Failed to check subscription status: ${error.toString()}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCheckingSubscription = false;
        });
      }
    }
  }

  Future<void> _handleSubscribeClick(BuildContext context) async {
    if (!mounted) return;

    setState(() => _isLoading = true);

    try {
      final subscriptionProvider = context.read<SubscriptionProvider>();
      if (subscriptionProvider == null) {
        throw Exception('SubscriptionProvider not found');
      }

      final isSubscribed =
          subscriptionProvider.isSubscribedToCreator(widget.creator.pk);
      if (isSubscribed) {
        final shouldUnsubscribe = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Unsubscribe?'),
            content: const Text('Are you sure you want to unsubscribe?'),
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
              await subscriptionProvider.unsubscribe(widget.creator.pk);
          if (success && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('Successfully unsubscribed'),
                backgroundColor: Theme.of(context).colorScheme.primary,
              ),
            );
          }
        }
      } else {
        // Show bottom sheet for payment
        final paymentResult = await showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => SubscriptionBottomSheet(
            subscriptionPrice: widget.creator.subscriptionPrice,
            creatorId: widget.creator.pk,
          ),
        );

        if (paymentResult != null && mounted) {
          final type = widget.creator.subscriptionPrice > 0
              ? SubscriptionType.paid
              : SubscriptionType.free;
          final success =
              await subscriptionProvider.subscribe(widget.creator.pk, type);

          if (success && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(type == SubscriptionType.free
                    ? 'Successfully subscribed to free plan'
                    : 'Successfully subscribed to premium plan'),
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
                'Error: ${error.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// This widget builds the modern animated subscribe button
  Widget _buildSubscribeButton(BuildContext context, bool isSubscribed) {
    final colorScheme = Theme.of(context).colorScheme;

    // If loading or checking subscription, show a spinner
    if (_isLoading || _isCheckingSubscription) {
      return Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
          ),
        ),
      );
    }

    return SafeArea(
      child: Container(
        constraints: const BoxConstraints(minWidth: double.infinity),
        child: InkWell(
          onTap: () => _handleSubscribeClick(context),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            // When subscribed, the container is filled; when unsubscribed, it's outlined
            decoration: BoxDecoration(
              color: isSubscribed ? colorScheme.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(8.0),
              border: Border.all(color: colorScheme.primary),
            ),
            // Slightly change the padding for a nicer animated “shrink/expand” effect
            padding: EdgeInsets.symmetric(
              vertical: 6.0,
              horizontal: isSubscribed ? 12.0 : 16.0,
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) =>
                  FadeTransition(opacity: animation, child: child),
              child: isSubscribed
                  ? Row(
                      key: const ValueKey('subscribed'),
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.check,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Subscribed',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    )
                  : Center(
                      child: Text(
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
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDarkMode = theme.brightness == Brightness.dark;

    return Consumer<SubscriptionProvider>(
      builder: (context, subscriptionProvider, child) {
        if (subscriptionProvider == null) {
          return const SizedBox.shrink();
        }

        final isSubscribed =
            subscriptionProvider.isSubscribedToCreator(widget.creator.pk);

        return GestureDetector(
          onTap: () {
            if (!mounted) return;
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    CreatorProfileScreen(creator: widget.creator),
              ),
            );
          },
          child: SizedBox(
            width: 140,
            child: Container(
              margin: const EdgeInsets.all(4.0),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface.withOpacity(0.8),
                borderRadius: BorderRadius.circular(12.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12.0),
                child: Stack(
                  children: [
                    Image.network(
                      widget.creator.profilePicUrl ??
                          'assets/images/Creator.png',
                      height: 120.0,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Image.asset(
                          'assets/images/Creator.png',
                          height: 120.0,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        );
                      },
                    ),
                    if (widget.creator.coverPicUrl != null)
                      Positioned(
                        top: 4.0,
                        right: 4.0,
                        child: Container(
                          padding: const EdgeInsets.all(4.0),
                          decoration: BoxDecoration(
                            color: colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                          child: SvgPicture.asset(
                            'assets/icons/vr_headset.svg',
                            width: 16.0,
                            height: 16.0,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    widget.creator.username ??
                                        'Unknown Creator',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: isDarkMode
                                          ? Colors.white
                                          : colorScheme.onSurface,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (widget.creator.isVerified)
                                  Icon(
                                    Icons.check_circle,
                                    color: isDarkMode
                                        ? Colors.blueAccent
                                        : colorScheme.primary,
                                    size: 14.0,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 2.0),
                            Row(
                              children: [
                                Icon(
                                  Icons.person,
                                  size: 12.0,
                                  color: isDarkMode
                                      ? Colors.white70
                                      : colorScheme.onSurface.withOpacity(0.7),
                                ),
                                const SizedBox(width: 2.0),
                                Text(
                                  '${formatSubscribers(widget.creator.subscribers)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 10,
                                    color: isDarkMode
                                        ? Colors.white70
                                        : colorScheme.onSurface
                                            .withOpacity(0.7),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4.0),
                            // Modern Animated Subscribe Button
                            SizedBox(
                              width: double.infinity,
                              child: _buildSubscribeButton(
                                context,
                                isSubscribed,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
