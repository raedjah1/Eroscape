// SquareIconTextButton:
//
// Purpose: A button with a square shape, containing an icon and text, often used for actions like "Add", "Delete", etc.
// Features:
// Icon and text displayed within a square button.
// Customizable size, color, and action.


import 'package:flutter/material.dart';
import 'package:flutter_bounceable/flutter_bounceable.dart';
import 'package:flutter_svg/flutter_svg.dart';

class SquareIconTextButton extends StatelessWidget {
  final Widget icon;
  final String text;
  final VoidCallback onPressed;
  final double size;
  final Color? color;

  const SquareIconTextButton({
    super.key,
    required this.icon,
    required this.text,
    required this.onPressed,
    this.size = 72.0,
    this.color,
  });
  @override
  Widget build(BuildContext context) {
    return Bounceable(
      scaleFactor: 0.7,
      onTap: onPressed,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: (color != null) ? color : const Color(0x33FFFFFF),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            const SizedBox(height: 4),
            Text(
              text,
              style: const TextStyle(color: Colors.white, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
