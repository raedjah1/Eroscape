import 'package:flutter/material.dart';
import 'package:pov/models/visions.dart';

/// A widget that displays the vision description and creator information
class VisionDescription extends StatelessWidget {
  final Vision vision;
  final bool expanded;
  final VoidCallback? onTap;

  const VisionDescription({
    super.key,
    required this.vision,
    this.expanded = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '@${vision.creator?.username ?? 'unknown'}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
              fontFamilyFallback: [
                'Apple Color Emoji',
                'Segoe UI Emoji',
                'Noto Color Emoji',
                'Android Emoji',
                'EmojiSymbols'
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            vision.description,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontFamilyFallback: [
                'Apple Color Emoji',
                'Segoe UI Emoji',
                'Noto Color Emoji',
                'Android Emoji',
                'EmojiSymbols'
              ],
            ),
            maxLines: expanded ? null : 2,
            overflow: expanded ? null : TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
} 