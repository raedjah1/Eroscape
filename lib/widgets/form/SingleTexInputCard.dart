// SingleTextInputCard:
//
// Purpose: A card containing a single text input field, typically used for forms or single-input prompts.
// Features:
// Label and placeholder for the input field.
// Card styling to distinguish it from the background.
// Input validation.
import 'package:flutter/material.dart';

class SingleTextInputCard extends StatelessWidget {
  final String label;
  final String? placeholder;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final FormFieldValidator<String>? validator;

  const SingleTextInputCard({
    super.key,
    required this.label,
    this.placeholder,
    required this.controller,
    this.keyboardType = TextInputType.text,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      elevation: 4,
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: controller,
              keyboardType: keyboardType,
              decoration: InputDecoration(
                hintText: placeholder,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              validator: validator,
            ),
          ],
        ),
      ),
    );
  }
}
