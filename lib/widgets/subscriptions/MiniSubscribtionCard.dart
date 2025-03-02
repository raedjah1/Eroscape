import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/widgets/bottomsheets/subscribtionbottomsheet.dart';
import 'package:pov/services/api/subscriptions_service.dart';
import 'package:pov/providers/SubscriptionProvider.dart';

class MiniSubscriptionCard extends StatefulWidget {
  final Creator creator;
  final VoidCallback onUnsubscribe;
  final Function(int) onTap;
  final bool isSelected;
  static const int maxNameLength = 10;

  const MiniSubscriptionCard({
    super.key,
    required this.creator,
    required this.onUnsubscribe,
    required this.onTap,
    this.isSelected = false,
  });

  @override
  State<MiniSubscriptionCard> createState() => _MiniSubscriptionCardState();
}

class _MiniSubscriptionCardState extends State<MiniSubscriptionCard> {
  bool _isLoading = false;

  String _truncateName(String name, int maxLength) {
    if (name.length <= maxLength) {
      return name;
    } else {
      return '${name.substring(0, maxLength)}...';
    }
  }

  Future<void> _handleSubscribeClick(BuildContext context) async {
    final subscriptionService =
        Provider.of<SubscriptionsService>(context, listen: false);
    final subscriptionProvider =
        Provider.of<SubscriptionProvider>(context, listen: false);

    setState(() => _isLoading = true);

    try {
      // First show the bottom sheet to get payment details
      final paymentResult = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => SubscriptionBottomSheet(
          creditCost: widget.creator.subscriptionPrice.toInt(),
          creatorId: widget.creator.pk,
        ),
      );

      if (paymentResult != null && context.mounted) {
        // Handle subscription based on payment type
        final response = paymentResult['paymentMethodId'] != null
            ? await subscriptionService.subscribeWithPaymentMethod(
                widget.creator.pk,
                paymentResult['paymentMethodId'],
              )
            : await subscriptionService.subscribe(
                widget.creator.pk,
                SubscriptionType.free,
              );

        if (response['error'] == true) {
          throw Exception(response['message']);
        }

        // Update UI state through provider
        await subscriptionProvider.fetchSubscriptions();

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Successfully subscribed!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Subscription failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleUnsubscribe(BuildContext context) async {
    final subscriptionService =
        Provider.of<SubscriptionsService>(context, listen: false);
    final subscriptionProvider =
        Provider.of<SubscriptionProvider>(context, listen: false);

    setState(() => _isLoading = true);

    try {
      final response = await subscriptionService.unsubscribe(widget.creator.pk);

      if (response['error'] == true) {
        throw Exception(response['message']);
      }

      // Update UI state
      await subscriptionProvider.fetchSubscriptions();
      widget.onUnsubscribe();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Successfully unsubscribed'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to unsubscribe: ${e.toString()}'),
            backgroundColor: Colors.red,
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

    return GestureDetector(
      onTap: () => widget.onTap(widget.creator.pk),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colorScheme.primary.withOpacity(0.21),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 6,
                      spreadRadius: 1,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: widget.isSelected
                  ? CircleAvatar(
                      radius: 32,
                      backgroundImage:
                          CachedNetworkImageProvider(widget.creator.profilePicUrl ?? ''),
                      onBackgroundImageError: (error, stackTrace) {
                        print('Error loading profile image: $error');
                      },
                      child: widget.creator.profilePicUrl == null
                          ? Image.asset('assets/images/Creator.png',
                              fit: BoxFit.cover)
                          : null,
                    )
                  : ColorFiltered(
                      colorFilter: ColorFilter.matrix([
                        0.5, 0.5, 0.5, 0, 0, // red
                        0.5, 0.5, 0.5, 0, 0, // green
                        0.5, 0.5, 0.5, 0, 0, // blue
                        0, 0, 0, 1, 0, // alpha
                      ]),
                      child: CircleAvatar(
                        radius: 32,
                        backgroundImage:
                            CachedNetworkImageProvider(widget.creator.profilePicUrl ?? ''),
                        onBackgroundImageError: (error, stackTrace) {
                          print('Error loading profile image: $error');
                        },
                        child: widget.creator.profilePicUrl == null
                            ? Image.asset('assets/images/Creator.png',
                                fit: BoxFit.cover)
                            : null,
                      ),
                    ),
              ),
              Positioned(
                bottom: -2,
                right: -2,
                child: GestureDetector(
                  onTap: _isLoading
                      ? null
                      : () {
                          if (widget.creator.isSubscribed) {
                            _handleUnsubscribe(context);
                          } else {
                            _handleSubscribeClick(context);
                          }
                        },
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: widget.creator.isSubscribed
                          ? colorScheme.primary
                          : colorScheme.secondary,
                      shape: BoxShape.circle,
                    ),
                    child: _isLoading
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Icon(
                            widget.creator.isSubscribed
                                ? Icons.check_circle
                                : Icons.add_circle,
                            size: 18,
                            color: Colors.white,
                          ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _truncateName(widget.creator.username ?? 'Unknown',
                MiniSubscriptionCard.maxNameLength),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
