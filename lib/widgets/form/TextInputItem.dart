//Features:
// Label for the text field
// Placeholder text
// Input validation
// Customizable keyboard type
// Ability to handle secure input (e.g., passwords)
// Error messages


import 'package:flutter/material.dart';

class TextInputItem extends StatelessWidget {
  final String label;
  final String? placeholder;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final FormFieldValidator<String>? validator;
  final bool isPassword;

  const TextInputItem({
    Key? key,
    required this.label,
    this.placeholder,
    required this.controller,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.isPassword = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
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
            obscureText: isPassword,
            decoration: InputDecoration(
              hintText: placeholder,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              errorStyle: TextStyle(
                color: Theme.of(context).indicatorColor,
                fontSize: 12,
              ),
            ),
            validator: validator,
          ),
        ],
      ),
    );
  }
}
