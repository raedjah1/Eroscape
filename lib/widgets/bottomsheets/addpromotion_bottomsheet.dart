import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:provider/provider.dart';

class AddPromotionBottomSheet extends StatefulWidget {
  const AddPromotionBottomSheet({super.key});

  @override
  _AddPromotionBottomSheetState createState() => _AddPromotionBottomSheetState();
}

class _AddPromotionBottomSheetState extends State<AddPromotionBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  String? _promotionType;
  final _promotionAmountController = TextEditingController();
  DateTime? _endDate;
  String? _redemptionLimit;
  bool _isSubmitting = false;

  final List<String> _promotionTypes = ['Discount', 'Free Trial'];
  final List<String> _redemptionLimits = ['50', '500', '5000', '50000', '500000', 'Unlimited'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(context, theme),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _buildDropdown(
                    'Promotion Type',
                    _promotionTypes,
                    _promotionType,
                    (value) {
                      setState(() {
                        _promotionType = value;
                        if (_promotionType == 'Free Trial') {
                          _promotionAmountController.clear();
                        }
                      });
                    },
                    theme,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildAmountField(
                    'Promotion Amount',
                    _promotionAmountController,
                    theme,
                    isEnabled: _promotionType != 'Free Trial',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildDateField(
              'End Date',
              _endDate,
              (date) => setState(() => _endDate = date),
              theme,
            ),
            const SizedBox(height: 16),
            _buildDropdown(
              'Redemption Limit',
              _redemptionLimits,
              _redemptionLimit,
              (value) => setState(() => _redemptionLimit = value),
              theme,
            ),
            const SizedBox(height: 24),
            _buildAddPromotionButton(theme),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeData theme) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          'ADD PROMOTION',
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.onSurface,
            fontFamily: 'GilroyBold',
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

  Widget _buildDropdown(String label, List<String> items, String? value, Function(String?) onChanged, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.6),
            fontFamily: 'GilroyMedium',
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: value,
          items: items.map((String value) {
            return DropdownMenuItem<String>(
              value: value,
              child: Text(value),
            );
          }).toList(),
          onChanged: onChanged,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface),
          dropdownColor: theme.colorScheme.surface,
          decoration: InputDecoration(
            filled: true,
            fillColor: theme.colorScheme.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: theme.colorScheme.outline),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: theme.colorScheme.outline),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: theme.colorScheme.primary),
            ),
          ),
          validator: (value) => value == null ? 'This field is required' : null,
        ),
      ],
    );
  }

  Widget _buildAmountField(String label, TextEditingController controller, ThemeData theme, {bool isEnabled = true}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.6),
            fontFamily: 'GilroyMedium',
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface),
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            filled: true,
            fillColor: theme.colorScheme.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: theme.colorScheme.outline),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: theme.colorScheme.outline),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: theme.colorScheme.primary),
            ),
            suffixIcon: Icon(
              Icons.percent,
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
          validator: (value) {
            if (_promotionType == 'Discount') {
              if (value == null || value.isEmpty) {
                return 'This field is required';
              }
            }
            return null;
          },
          enabled: isEnabled,
        ),
      ],
    );
  }

  Widget _buildDateField(String label, DateTime? date, Function(DateTime?) onChanged, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.6),
            fontFamily: 'GilroyMedium',
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () => _selectDate(context, date, onChanged),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: theme.colorScheme.outline),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  date != null ? DateFormat('yyyy-MM-dd').format(date) : 'Select Date',
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface),
                ),
                Icon(Icons.calendar_today, color: theme.colorScheme.onSurface.withOpacity(0.6)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _selectDate(BuildContext context, DateTime? initialDate, Function(DateTime?) onChanged) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
    );
    if (picked != null) {
      onChanged(picked);
    }
  }

  Widget _buildAddPromotionButton(ThemeData theme) {
    return InkWell(
      onTap: _isSubmitting ? null : _submitForm,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: _isSubmitting ? theme.colorScheme.primary.withOpacity(0.7) : theme.colorScheme.primary,
          borderRadius: BorderRadius.circular(8),
        ),
        child: _isSubmitting
            ? const Center(
                child: SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    strokeWidth: 2,
                  ),
                ),
              )
            : const Text(
                'Add Promotion',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isSubmitting = true;
      });
      
      final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
      
      final promotionData = {
        'promotionType': _promotionType == 'Discount' ? 'discount' : 'free_trial',
        'promotionAmount': _promotionType == 'Free Trial' ? null : _promotionAmountController.text,
        'endDate': _endDate != null ? DateFormat('yyyy-MM-dd').format(_endDate!) : null,
        'redemptionLimit': _redemptionLimit,
      };

      final result = await profileProvider.addPromotion(promotionData);

      setState(() {
        _isSubmitting = false;
      });

      if (result['error'] == null) {
        // Show a success message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Promotion added successfully')),
        );
      } else {
        // If there's an error, show an error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to add promotion: ${result['message']}')),
        );
      }
      
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _promotionAmountController.dispose();
    super.dispose();
  }
}
