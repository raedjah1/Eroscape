import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:pov/services/stripe_service.dart';
import 'package:pov/themes/app_fonts.dart';

class AddPaymentMethodBottomSheet extends StatefulWidget {
  final Function() onPaymentMethodAdded;

  const AddPaymentMethodBottomSheet({
    super.key,
    required this.onPaymentMethodAdded,
  });

  @override
  State<AddPaymentMethodBottomSheet> createState() =>
      _AddPaymentMethodBottomSheetState();
}

class _AddPaymentMethodBottomSheetState
    extends State<AddPaymentMethodBottomSheet> {
  bool _isAddingCard = false;
  bool _isCardComplete = false;
  String? _cardError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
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
          _buildHeader(theme),
          const SizedBox(height: 24),
          _buildCardField(theme),
          if (_cardError != null) _buildErrorText(_cardError!),
          const SizedBox(height: 24),
          _buildAddButton(theme),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return Row(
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
          onPressed: _isAddingCard ? null : () => Navigator.pop(context),
        ),
      ],
    );
  }

  Widget _buildCardField(ThemeData theme) {
    return CardField(
      onCardChanged: (card) {
        setState(() {
          _isCardComplete = card?.complete ?? false;
          _cardError = null;
        });
      },
      style: TextStyle(
        color: theme.colorScheme.onSurface,
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: theme.colorScheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: theme.colorScheme.primary,
            width: 1,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: theme.colorScheme.primary.withOpacity(0.5),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: theme.colorScheme.primary,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: theme.colorScheme.error,
            width: 1,
          ),
        ),
      ),
    );
  }

  Widget _buildErrorText(String error) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        error,
        style: TextStyle(
          color: Theme.of(context).colorScheme.error,
          fontFamily: AppFonts.gilroyMedium,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildAddButton(ThemeData theme) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 50,
      child: ElevatedButton(
        onPressed: (_isCardComplete && !_isAddingCard)
            ? _handleAddPaymentMethod
            : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF8BC34A),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: _isAddingCard
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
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
    );
  }

  Future<void> _handleAddPaymentMethod() async {
    setState(() {
      _isAddingCard = true;
      _cardError = null;
    });

    try {
      final paymentMethod = await Stripe.instance.createPaymentMethod(
        params: const PaymentMethodParams.card(
          paymentMethodData: PaymentMethodData(),
        ),
      );

      final addResult = await StripeService.addPaymentMethod(paymentMethod.id);

      if (!mounted) return;

      if (addResult['success']) {
        widget.onPaymentMethodAdded();
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Payment method added successfully'),
            backgroundColor: Color(0xFF8BC34A),
          ),
        );
      } else {
        throw Exception(addResult['error']);
      }
    } catch (e) {
      setState(() {
        _cardError = e.toString();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add payment method: ${e.toString()}'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isAddingCard = false;
        });
      }
    }
  }
}
