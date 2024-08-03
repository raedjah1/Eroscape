/// A widget to display a live indicator for visions.
/// Displays a "LIVE" or "PREVIEW" text based on the `live` status.
/// Customizable for colors and padding for better UX.

import 'package:flutter/material.dart';

class LiveIndicatorWidget extends StatelessWidget {
  const LiveIndicatorWidget({
    Key? key,
    this.live = false,
    this.text = 'LIVE',
    this.activeColor = const Color(0xFFEA4335),
    this.inactiveColor = const Color(0xB3FFFFFF),
    this.textColor = Colors.white,
    this.fontSize = 14,
    this.fontWeight = FontWeight.w600,
    this.horizontalPadding = 10,
    this.verticalPadding = 6,
  }) : super(key: key);

  final bool live;
  final String text;
  final Color activeColor;
  final Color inactiveColor;
  final Color textColor;
  final double fontSize;
  final FontWeight fontWeight;
  final double horizontalPadding;
  final double verticalPadding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9),
        color: live ? activeColor : inactiveColor,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: verticalPadding),
        child: Center(
          child: Text(
            text,
            style: TextStyle(
              color: textColor,
              fontSize: fontSize,
              fontWeight: fontWeight,
            ),
          ),
        ),
      ),
    );
  }
}
