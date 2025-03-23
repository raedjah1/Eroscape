// SquareIconTextButton:
//
// Purpose: A button with a square shape, containing an icon and text, often used for actions like "Add", "Delete", etc.
// Features:
// Icon and text displayed within a square button.
// Customizable size, color, and action.

import 'package:flutter/material.dart';
import 'package:flutter_bounceable/flutter_bounceable.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'dart:ui';

class SquareIconTextButton extends StatelessWidget {
  final Widget icon;
  final String text;
  final VoidCallback onPressed;
  final double size;
  final Color? color;
  final bool useShadow;
  final bool useGradient;
  final bool persistVisibility; // Flag to determine if this button should remain visible during UI fade-outs
  
  const SquareIconTextButton({
    super.key,
    required this.icon,
    required this.text,
    required this.onPressed,
    this.size = 62.0, // Smaller default size for better proportions
    this.color,
    this.useShadow = true,
    this.useGradient = false,
    this.persistVisibility = false, // Default is false, needs to be explicitly set for buttons that should remain visible
  });

  @override
  Widget build(BuildContext context) {
    return Bounceable(
      scaleFactor: 0.85,
      onTap: onPressed,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15), // More rounded corners
          // Only apply shadow if useShadow is true
          boxShadow: useShadow ? [
            BoxShadow(
              color: Colors.black.withOpacity(0.1), // Much more subtle shadow
              blurRadius: 3,
              offset: const Offset(0, 1),
              spreadRadius: 0,
            ),
          ] : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15), // Match the container's border radius
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3), // Subtle blur for frosted effect
            child: Container(
              decoration: BoxDecoration(
                color: (color != null) 
                    ? color!.withOpacity(persistVisibility ? 0.25 : 0.2) // More transparent
                    : Colors.black.withOpacity(persistVisibility ? 0.25 : 0.15), // More transparent
                borderRadius: BorderRadius.circular(15),
                gradient: useGradient ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    (color ?? Colors.black.withOpacity(0.3)).withOpacity(0.35),
                    (color ?? Colors.black.withOpacity(0.1)).withOpacity(0.2),
                  ],
                ) : null,
                border: Border.all(
                  color: Colors.white.withOpacity(0.1), // Subtle border
                  width: 0.5,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  icon,
                  const SizedBox(height: 6),
                  Text(
                    text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
