import 'package:flutter/material.dart';
import 'package:pov/themes/app_fonts.dart';

class TagChip extends StatelessWidget {
  const TagChip({super.key, 
    required this.label,
    required this.onDeleted,
    required this.index,
  });

  final String label;
  final ValueChanged<int> onDeleted;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 8.0, bottom: 8.0),
      child: Chip(
        labelPadding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.0),
        label: Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontFamily: AppFonts.gilroyMedium,
          ),
        ),
        deleteIcon: Icon(
          Icons.close,
          size: 16,
          color: Theme.of(context).colorScheme.onSurface,
        ),
        onDeleted: () {
          onDeleted(index);
        },
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(50),
        ),
      ),
    );
  }
}