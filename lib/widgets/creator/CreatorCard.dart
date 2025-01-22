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
  bool _isSubscribed = false;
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
      final result = await context
          .read<SubscriptionProvider>()
          .checkSubscriptionStatus(widget.creator.pk);

      if (mounted) {
        setState(() {
          _isSubscribed = result['is_subscribed'] ?? false;
        });
      }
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

      if (_isSubscribed) {
        final success =
            await subscriptionProvider.unsubscribe(widget.creator.pk);
        if (success && mounted) {
          setState(() => _isSubscribed = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Successfully unsubscribed'),
              backgroundColor: Theme.of(context).colorScheme.primary,
            ),
          );
        }
      } else {
        final paymentResult = await showModalBottomSheet<Map<String, dynamic>>(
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
            setState(() => _isSubscribed = true);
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDarkMode = theme.brightness == Brightness.dark;

    return Consumer<SubscriptionProvider>(
        builder: (context, subscriptionProvider, child) {
      return GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  CreatorProfileScreen(creator: widget.creator),
            ),
          );
        },
        child: SizedBox(
          width: 180,
          child: Container(
            margin: const EdgeInsets.all(8.0),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withOpacity(0.8),
              borderRadius: BorderRadius.circular(16.0),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16.0),
              child: Stack(
                children: [
                  Image.network(
                    widget.creator.profilePicUrl ?? 'assets/images/Creator.png',
                    height: 150.0,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Image.asset(
                        'assets/images/Creator.png',
                        height: 150.0,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      );
                    },
                  ),
                  if (widget.creator.coverPicUrl != null)
                    Positioned(
                      top: 8.0,
                      right: 8.0,
                      child: Container(
                        padding: const EdgeInsets.all(6.0),
                        decoration: BoxDecoration(
                          color: colorScheme.primary,
                          shape: BoxShape.circle,
                        ),
                        child: SvgPicture.asset(
                          'assets/icons/vr_headset.svg',
                          width: 20.0,
                          height: 20.0,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  widget.creator.username ?? 'Unknown Creator',
                                  style: theme.textTheme.bodyLarge?.copyWith(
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
                                  size: 16.0,
                                ),
                            ],
                          ),
                          const SizedBox(height: 4.0),
                          Row(
                            children: [
                              Icon(Icons.person,
                                  size: 14.0,
                                  color: isDarkMode
                                      ? Colors.white70
                                      : colorScheme.onSurface.withOpacity(0.7)),
                              const SizedBox(width: 4.0),
                              Text(
                                '${formatSubscribers(widget.creator.subscribers)} Subscribers',
                                style: theme.textTheme.bodySmall?.copyWith(
                                    color: isDarkMode
                                        ? Colors.white70
                                        : colorScheme.onSurface
                                            .withOpacity(0.7)),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8.0),
                          SizedBox(
                            width: double.infinity,
                            child: _isLoading || _isCheckingSubscription
                                ? Center(
                                    child: SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                                colorScheme.primary),
                                      ),
                                    ),
                                  )
                                : OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      side: BorderSide(
                                          color: colorScheme.primary),
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(12.0),
                                      ),
                                      backgroundColor: isDarkMode
                                          ? Colors.transparent
                                          : colorScheme.surface,
                                    ),
                                    onPressed: () =>
                                        _handleSubscribeClick(context),
                                    child: Text(
                                      _isSubscribed
                                          ? 'Subscribed'
                                          : 'Subscribe',
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: colorScheme.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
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
    });
  }
}
