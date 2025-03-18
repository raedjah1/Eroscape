import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/PaymentsProvider.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/screens/spectator_screens/pov_credits_store_screen.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/screens/creator_screens/creator_profile_screen.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';

class PurchasePayPerViewBottomSheet extends StatefulWidget {
  final Vision vision;

  const PurchasePayPerViewBottomSheet({
    super.key,
    required this.vision,
  });

  @override
  _PurchasePayPerViewBottomSheetState createState() => _PurchasePayPerViewBottomSheetState();
}

class _PurchasePayPerViewBottomSheetState extends State<PurchasePayPerViewBottomSheet> {
  bool _isLoading = false;

  void _showInsufficientCreditsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Insufficient Credits'),
        content: const Text('You don\'t have enough credits to purchase this vision. Would you like to get more credits?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close purchase sheet
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const POVCreditsStoreScreen(),
                ),
              );
            },
            child: const Text('Get Credits'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final paymentsProvider = context.watch<PaymentsProvider>();
    final visionProvider = context.watch<VisionProvider>();
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context, theme),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Your Balance: ',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.7),
                ),
              ),
              SvgPicture.asset(
                'assets/icons/pov_coin.svg',
                width: 16,
                height: 16,
              ),
              const SizedBox(width: 4),
              Text(
                paymentsProvider.creditBalance.toString(),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const POVCreditsStoreScreen(),
                    ),
                  );
                },
                child: LocalizedText(
                  AppStrings.getMore,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.colorScheme.primary.withOpacity(0.3)),
            ),
            child: Column(
              children: [
                Text(
                  'Purchase this Vision',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SvgPicture.asset(
                      'assets/icons/pov_coin.svg',
                      width: 32,
                      height: 32,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${widget.vision.ppvPrice?.toInt() ?? 0}',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Get unlimited access to this vision',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _buildPurchaseButton(theme, paymentsProvider, visionProvider),
          if (widget.vision.creator != null)
            _buildViewCreatorButton(theme),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeData theme) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 50,
          height: 5,
          decoration: BoxDecoration(
            color: theme.colorScheme.onSurface.withOpacity(0.3),
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(
            icon: Icon(Icons.close, color: theme.colorScheme.onSurface),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    );
  }

  Widget _buildPurchaseButton(ThemeData theme, PaymentsProvider paymentsProvider, VisionProvider visionProvider) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0.0, vertical: 8.0),
      child: InkWell(
        onTap: _isLoading ? null : () async {
          final price = widget.vision.ppvPrice?.toInt() ?? 0;
          
          if (price > paymentsProvider.creditBalance) {
            _showInsufficientCreditsDialog();
            return;
          }

          setState(() => _isLoading = true);

          try {
            final result = await visionProvider.purchasePayPerView(widget.vision.pk);
            
            if (result['success'] && mounted) {
              // Refresh the user's credit balance
              await paymentsProvider.refreshCreditBalance();
              
              // Get the updated vision information
              try {
                final visionInfo = await visionProvider.getVisionInfo(widget.vision.pk);
                
                if (!visionInfo.containsKey('error') && mounted) {
                  // Update the vision in the provider to trigger UI updates
                  // This ensures that all VisionCard widgets displaying this vision 
                  // will be updated to show the unlocked state automatically
                  await visionProvider.updateVisionAfterPurchase(widget.vision.pk);
                  
                  // Return success
                  Navigator.of(context).pop(true);
                } else if (mounted) {
                  // Show error from vision info
                  throw Exception(visionInfo['message'] ?? 'Failed to update vision data');
                }
              } catch (e) {
                if (mounted) {
                  // Show error but still return success since payment went through
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Purchase successful, but failed to refresh vision data: ${e.toString()}'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                  Navigator.of(context).pop(true);
                }
              }
            } else if (mounted) {
              String errorMessage = result['message'] ?? 'Failed to purchase vision';
              String dialogTitle = 'Error';
              bool showGetCredits = false;

              if (result['message']?.contains('Insufficient credits') == true) {
                dialogTitle = 'Insufficient Credits';
                errorMessage = 'You don\'t have enough credits to purchase this vision.';
                showGetCredits = true;
              } else if (result['message']?.contains('already purchased') == true) {
                dialogTitle = 'Already Purchased';
                errorMessage = 'You have already purchased this vision.';
              } else if (result['message']?.contains('not pay-per-view') == true) {
                dialogTitle = 'Not Available';
                errorMessage = 'This vision is not available for pay-per-view purchase.';
              } else if (result['message']?.contains('Vision not found') == true) {
                dialogTitle = 'Vision Not Found';
                errorMessage = 'This vision is no longer available.';
              }

              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text(dialogTitle),
                  content: Text(errorMessage),
                  actions: [
                    if (showGetCredits) ...[
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const POVCreditsStoreScreen(),
                            ),
                          );
                        },
                        child: const Text('Get Credits'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                    ] else
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('OK'),
                      ),
                  ],
                ),
              );
            }
          } catch (e) {
            if (mounted) {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Error'),
                  content: Text('An unexpected error occurred while processing your purchase. Please try again later.\n\nError: ${e.toString()}'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            }
          } finally {
            if (mounted) {
              setState(() => _isLoading = false);
            }
          }
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16.0),
          decoration: BoxDecoration(
            border: Border.all(color: theme.colorScheme.primary.withOpacity(0.2)),
            borderRadius: BorderRadius.circular(8),
            color: _isLoading ? theme.colorScheme.primary.withOpacity(0.5) : theme.colorScheme.primary,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (_isLoading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              else
                const Text(
                  'Purchase Now',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildViewCreatorButton(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0.0, vertical: 8.0),
      child: InkWell(
        onTap: () {
          if (widget.vision.creator != null) {
            Navigator.pop(context); // Close the bottom sheet
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => CreatorProfileScreen(
                  creator: widget.vision.creator!,
                ),
              ),
            );
          }
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16.0),
          decoration: BoxDecoration(
            border: Border.all(color: theme.colorScheme.primary.withOpacity(0.2)),
            borderRadius: BorderRadius.circular(8),
            color: theme.colorScheme.surface,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.person,
                color: theme.colorScheme.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'View Creator',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
