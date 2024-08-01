// Analysis
// The GenericButton and GenericButtonInverted widgets provide reusable button styles for the application. The GenericButton is a standard filled button, while the GenericButtonInverted is a button with a border and transparent background.
//
// Use Case
// Reusability: These buttons are meant to be used across the application wherever a button is needed.
// Customization: They allow customization of width, height, color, and border radius.
// Styling Consistency: Ensures that buttons across the application follow a consistent style.



import 'package:flutter/material.dart';

class GenericButton extends StatelessWidget {
  const GenericButton({
    Key? key,
    required this.child,
    required this.action,
    this.width = double.infinity,
    this.height = 62,
    this.color,
    this.radius = 8,
  }) : super(key: key);

  final Widget child;
  final VoidCallback action;
  final double width;
  final double height;
  final Color? color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      height: height,
      width: width,
      child: TextButton(
        onPressed: action,
        style: TextButton.styleFrom(
          backgroundColor: color ?? theme.primaryColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
          padding: EdgeInsets.zero,
        ),
        child: child,
      ),
    );
  }
}

class GenericButtonInverted extends StatelessWidget {
  const GenericButtonInverted({
    Key? key,
    required this.child,
    required this.action,
    this.width = double.infinity,
    this.height = 62,
    this.radius = 8,
  }) : super(key: key);

  final Widget child;
  final VoidCallback action;
  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      height: height,
      width: width,
      child: TextButton(
        onPressed: action,
        style: TextButton.styleFrom(
          backgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
            side: BorderSide(color: theme.primaryColor),
          ),
          padding: EdgeInsets.zero,
        ),
        child: child,
      ),
    );
  }
}
