import 'package:flutter/material.dart';
import 'package:readmore/readmore.dart';

class CreatorInfoSection extends StatelessWidget {
  final String creatorName;
  final int
      subscriberCount; // Change to int to match the CreatorCard methodology
  final String bio;
  final bool isVerified;

  const CreatorInfoSection({
    super.key,
    required this.creatorName,
    required this.subscriberCount,
    required this.bio,
    this.isVerified = false,
  });

  // Utility function to format subscriber numbers
  String formatSubscribers(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}k';
    } else {
      return count.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 24.0),
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20.0),
        gradient: LinearGradient(
          colors: [
            Colors.blueGrey.withOpacity(0.2),
            Colors.blueGrey.withOpacity(0.2)
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  creatorName,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: 8),
              if (isVerified)
                Tooltip(
                  message: "Verified Creator",
                  child: Icon(Icons.check_circle,
                      color: theme.colorScheme.primary, size: 20.0),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${formatSubscribers(subscriberCount)} Subscribers',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 12.0),
          ReadMoreText(
            bio.isNotEmpty ? bio : 'This creator has not provided a bio yet.',
            trimLines: 1,
            colorClickableText: theme.colorScheme.primary,
            trimMode: TrimMode.Line,
            trimCollapsedText: 'Show more',
            trimExpandedText: 'Show less',
            style: theme.textTheme.bodyLarge?.copyWith(
              fontStyle: bio.isNotEmpty ? FontStyle.normal : FontStyle.italic,
              color: bio.isNotEmpty
                  ? theme.colorScheme.onSurface
                  : theme.colorScheme.onSurface.withOpacity(0.6),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
