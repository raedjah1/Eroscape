// SquareIconTextButton:
//
// Purpose: A button with a square shape, containing an icon and text, often used for actions like "Add", "Delete", etc.
// Features:
// Icon and text displayed within a square button.
// Customizable size, color, and action.


import 'package:flutter/material.dart';
import 'package:flutter_bounceable/flutter_bounceable.dart';

class SquareIconTextButton extends StatelessWidget {
  final Widget icon;
  final String text;
  final VoidCallback onPressed;
  final double size;
  final Color? color;
  final Color? textColor;

  const SquareIconTextButton({
    super.key,
    required this.icon,
    required this.text,
    required this.onPressed,
    this.size = 72.0,
    this.color,
    this.textColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color?.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: IconButton(
            icon: icon,
            onPressed: onPressed,
            padding: EdgeInsets.zero,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          text,
          style: TextStyle(
            color: textColor,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
