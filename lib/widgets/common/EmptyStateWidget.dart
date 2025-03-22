import 'package:flutter/material.dart';
import 'package:pov/widgets/common/localized_text.dart';

class EmptyStateWidget extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? hashtag;
  final String? secondaryMessage;

  const EmptyStateWidget({
    Key? key,
    required this.icon,
    required this.message,
    this.hashtag,
    this.secondaryMessage,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 48,
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                    fontWeight: FontWeight.w500,
                  ),
              children: [
                TextSpan(text: '$message '),
                if (hashtag != null) ...[
                  const TextSpan(text: 'for '),
                  TextSpan(
                    text: '#$hashtag',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: LocalizedText(
              secondaryMessage ?? 
                  (hashtag != null
                      ? 'Try a different hashtag or check back later'
                      : 'Check back later for new content'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                  ),
            ),
          ),
        ],
      ),
    );
  }
} 