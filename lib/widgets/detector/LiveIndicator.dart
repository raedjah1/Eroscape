

/// A sub-widget for displaying the live indicator of a vision.
/// This widget handles the display and positioning of the live
/// indicator based on whether the vision is live or a preview.

import 'package:flutter/material.dart';
import 'package:pov/models/visions.dart';
import 'LiveIndicatorWidget.dart';

class LiveIndicator extends StatelessWidget {
  final double width;
  final Vision vision;
  final bool preview;

  const LiveIndicator({
    Key? key,
    required this.width,
    required this.vision,
    required this.preview,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 10,
      right: width == 233 ? 10 : 20,
      child: LiveIndicatorWidget(
        live: vision.live,
        text: preview ? 'PREVIEW' : 'LIVE',
        activeColor: const Color(0xFFEA4335), // You can customize the colors here
        inactiveColor: Colors.white.withOpacity(0.3),
        textColor: Colors.white,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        horizontalPadding: 10,
        verticalPadding: 6,
      ),
    );
  }
}

