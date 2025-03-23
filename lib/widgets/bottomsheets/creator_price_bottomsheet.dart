import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/SubscriptionProvider.dart';
import 'package:pov/providers/ProfileProvider.dart';

class CreatorPriceBottomSheet extends StatefulWidget {
  final Function(double)? onPriceUpdated;
  
  const CreatorPriceBottomSheet({
    super.key,
    this.onPriceUpdated,
  });

  @override
  State<CreatorPriceBottomSheet> createState() => _CreatorPriceBottomSheetState();
}

class _CreatorPriceBottomSheetState extends State<CreatorPriceBottomSheet> {
  static const int minCredits = 10;
  static const int maxCredits = 10000;
  late int _currentCredits;
  bool _isUpdating = false;
  late final TextEditingController _textController;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final creator = context.read<ProfileProvider>().creator;
    // Initialize with creator's credit amount if valid, otherwise use minimum
    _currentCredits = _validateCredits((creator?.subscriptionPrice ?? 0) * 100);
    _textController = TextEditingController(text: _currentCredits.toString());
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  int _validateCredits(double credits) {
    final intCredits = credits.toInt();
    if (intCredits < minCredits || intCredits > maxCredits) {
      return minCredits;
    }
    return intCredits;
  }

  void _validateAndUpdateCredits(String value) {
    // Allow empty field during typing
    if (value.isEmpty) {
      setState(() {
        _errorText = null; // Clear error during typing
      });
      return;
    }

    int? parsedValue = int.tryParse(value);
    if (parsedValue == null) {
      setState(() {
        _errorText = 'Please enter a valid number';
      });
      return;
    }

    // Allow any number during typing, only show error message
    if (parsedValue < minCredits) {
      setState(() {
        _errorText = 'Minimum credits is $minCredits';
        _currentCredits = parsedValue; // Still update current credits
      });
      return;
    }

    if (parsedValue > maxCredits) {
      setState(() {
        _errorText = 'Maximum credits is $maxCredits';
        _currentCredits = parsedValue; // Still update current credits
      });
      return;
    }

    setState(() {
      _errorText = null;
      _currentCredits = parsedValue;
    });
  }

  // Add this method to validate on focus loss or submission
  void _validateFinalValue() {
    final value = _textController.text;
    if (value.isEmpty) {
      setState(() {
        _currentCredits = minCredits;
        _textController.text = minCredits.toString();
        _errorText = null;
      });
      return;
    }

    int? parsedValue = int.tryParse(value);
    if (parsedValue == null) {
      setState(() {
        _currentCredits = minCredits;
        _textController.text = minCredits.toString();
        _errorText = null;
      });
      return;
    }

    // Enforce min/max only on final validation
    if (parsedValue < minCredits) {
      setState(() {
        _currentCredits = minCredits;
        _textController.text = minCredits.toString();
        _errorText = null;
      });
      return;
    }

    if (parsedValue > maxCredits) {
      setState(() {
        _currentCredits = maxCredits;
        _textController.text = maxCredits.toString();
        _errorText = null;
      });
      return;
    }

    setState(() {
      _currentCredits = parsedValue;
      _errorText = null;
    });
  }

  Future<void> _updatePrice() async {
    if (_isUpdating) return;

    // Validate the final value before sending to the backend
    _validateFinalValue();
    
    // Ensure we have a valid non-zero credit amount
    if (_currentCredits <= 0) {
      setState(() {
        _currentCredits = minCredits;
        _textController.text = minCredits.toString();
      });
    }
    
    setState(() {
      _isUpdating = true;
    });

    try {
      final subscriptionProvider = context.read<SubscriptionProvider>();
      
      // The API expects the price in dollars, not credits
      // Our conversion is 100 credits = $1
      final dollarAmount = _currentCredits / 10.0;
      
      // Debug the values being sent
      print('Sending price update - Credits: $_currentCredits, Dollar amount: $dollarAmount');
      
      // Make sure we're sending a non-null value with proper precision
      final success = await subscriptionProvider.updateCreatorPrice(double.parse(dollarAmount.toStringAsFixed(2)));

      if (success && mounted) {
        // Update parent with the successful price
        widget.onPriceUpdated?.call(dollarAmount);
        
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Price updated to \$${dollarAmount.toStringAsFixed(2)} per month'),
              backgroundColor: Theme.of(context).colorScheme.primary,
            ),
          );
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to update subscription price'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        print('Error updating price: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'MONTHLY SUBSCRIPTION CREDITS',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Premium subscribers will receive this amount of credits each month for full access to your Visions, Live Streams and Events.',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      '\$1',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      ' = ',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 14,
                      ),
                    ),
                    SvgPicture.asset(
                      'assets/icons/pov_coin.svg',
                      width: 16,
                      height: 16,
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      '10',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(
                      'assets/icons/pov_coin.svg',
                      width: 24,
                      height: 24,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _currentCredits.toString(),
                      style: const TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _textController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Enter credits',
                    hintStyle: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                      fontSize: 16,
                    ),
                    errorText: _errorText,
                    errorStyle: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 12,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Theme.of(context).colorScheme.primary, 
                        width: 2
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    filled: true,
                    fillColor: Theme.of(context).colorScheme.surface,
                  ),
                  onChanged: _validateAndUpdateCredits,
                  onSubmitted: (_) {
                    _validateFinalValue();
                  },
                  onEditingComplete: _validateFinalValue,
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Min: $minCredits',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      'Max: $maxCredits',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _isUpdating ? null : _updatePrice,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              fixedSize: const Size.fromHeight(48),
            ),
            child: _isUpdating
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text(
                    'Confirm Credits',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
