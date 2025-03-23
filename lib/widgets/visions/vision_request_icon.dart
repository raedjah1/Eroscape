import 'package:flutter/material.dart';
import 'package:pov/widgets/visions/vision_request_bottomsheet.dart';

class VisionRequestIcon extends StatelessWidget {
  final int creatorId;
  final String creatorUsername;

  const VisionRequestIcon({
    Key? key,
    required this.creatorId,
    required this.creatorUsername,
  }) : super(key: key);

  void _openVisionRequestBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => VisionRequestBottomSheet(
        creatorId: creatorId,
        creatorUsername: creatorUsername,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // You could use something like Icons.video_call_outlined here,
    // or any icon that best represents "vision request."
    // Using workspace_premium_outlined just as a placeholder.
    final IconData iconData = Icons.workspace_premium_outlined;

    return IconButton(
      onPressed: () => _openVisionRequestBottomSheet(context),
      tooltip: 'Request Private Vision',
      style: IconButton.styleFrom(
        // Minimal padding so the gradient circle dominates
        padding: EdgeInsets.zero,
        // Slightly bigger clickable area
        minimumSize: const Size(48, 48),
      ),
      icon: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          // A bold, sleek gradient—similar style as membership icon
          gradient: LinearGradient(
            colors: [
              colorScheme.primary,
              colorScheme.secondary,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: colorScheme.shadow.withOpacity(0.3),
              blurRadius: 4.0,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(
          iconData,
          size: 22,
          // A light/white color so it pops against the gradient
          color: colorScheme.onPrimary,
        ),
      ),
    );
  }
}
