import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';

class TipBottomSheet extends StatefulWidget {
  final Function(String message, double amount) onSendTip;

  const TipBottomSheet({super.key, required this.onSendTip});

  @override
  _TipBottomSheetState createState() => _TipBottomSheetState();
}

class _TipBottomSheetState extends State<TipBottomSheet> {
  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  int _charCount = 0;
  final int _maxChars = 350;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _messageController.addListener(_updateCharCount);
  }

  void _updateCharCount() {
    setState(() {
      _charCount = _messageController.text.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
          Text(
            'Your message will be highlighted for both the creator and viewers.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.6),
              fontFamily: 'GilroyRegular',
            ),
          ),
          const SizedBox(height: 16),
          _buildMessageInput(theme),
          const SizedBox(height: 16),
          _buildAmountInput(theme),
          const SizedBox(height: 8),
          _buildSendButton(theme),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeData theme) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          'Show your Support!',
          style: theme.textTheme.titleLarge
              ?.copyWith(color: theme.colorScheme.onSurface),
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

  Widget _buildMessageInput(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          TextField(
            controller: _messageController,
            style: theme.textTheme.bodyLarge
                ?.copyWith(color: theme.colorScheme.onSurface),
            maxLines: 3,
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: 'Enter your message here...',
              hintStyle: TextStyle(
                  color: theme.colorScheme.onSurface.withOpacity(0.5)),
            ),
          ),
          Text(
            '$_charCount/$_maxChars',
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.5)),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountInput(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Row(
        children: [
          SvgPicture.asset(
            'assets/icons/tip_outlined_green.svg',
            color: theme.colorScheme.primary,
            width: 32,
            height: 32,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _amountController,
              style: theme.textTheme.bodyLarge
                  ?.copyWith(color: theme.colorScheme.onSurface),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
              ],
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: '0.00 USD',
                hintStyle: TextStyle(
                    color: theme.colorScheme.onSurface.withOpacity(0.5)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSendButton(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0.0, vertical: 8.0),
      child: InkWell(
        onTap: _isLoading ? null : () async {
          final message = _messageController.text;
          final amount = double.tryParse(_amountController.text) ?? 0.0;
          
          if (amount <= 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Please enter a valid amount')),
            );
            return;
          }

          setState(() => _isLoading = true);

          try {
            await widget.onSendTip(message, amount);
            Navigator.of(context).pop();
          } catch (e) {
            String errorMessage = 'Failed to send tip';
            
            // Handle specific error cases
            if (e.toString().contains('Comment.user')) {
              errorMessage = 'Unable to process tip: User authentication error';
            }

            if (mounted) {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Error'),
                  content: Text(errorMessage),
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
            border: Border.all(color: const Color(0xFF9ccc65).withOpacity(0.2)),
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
                  'Send Tip',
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

  @override
  void dispose() {
    _messageController.dispose();
    _amountController.dispose();
    super.dispose();
  }
}
