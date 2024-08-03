// DropdownWidget
// Purpose: This widget will be a reusable dropdown component that allows users to select from a list of options.
// It should handle displaying the selected option and updating when a new option is chose



import 'package:flutter/material.dart';

class DropdownWidget extends StatelessWidget {
  final String hint;
  final List<String> options;
  final String? selectedOption;
  final ValueChanged<String?> onChanged;

  const DropdownWidget({
    Key? key,
    required this.hint,
    required this.options,
    required this.selectedOption,
    required this.onChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return DropdownButton<String>(
      hint: Text(hint),
      value: selectedOption,
      icon: Icon(Icons.arrow_downward),
      iconSize: 24,
      elevation: 16,
      style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
      underline: Container(
        height: 2,
        color: Theme.of(context).colorScheme.primary,
      ),
      onChanged: onChanged,
      items: options.map<DropdownMenuItem<String>>((String value) {
        return DropdownMenuItem<String>(
          value: value,
          child: Text(value),
        );
      }).toList(),
    );
  }
}
