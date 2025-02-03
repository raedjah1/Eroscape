import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/screens/creator_screens/creator_watch_pov_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';

class CreatorVisionCard extends StatelessWidget {
  final Vision vision;
  final VoidCallback? onTap;

  const CreatorVisionCard({
    super.key,
    required this.vision,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CreatorWatchPovScreen(
              singleVision: vision,
              enableRecommendations: false,
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(8)),
              child: SizedBox(
                width: 128,
                height: 128,
                child: vision.thumbnail.startsWith('http')
                  ? CachedNetworkImage(
                      imageUrl: vision.thumbnail,
                      fit: BoxFit.cover,
                      errorWidget: (context, url, error) {
                        debugPrint('Error loading thumbnail: $error');
                        return Container(
                          color: theme.colorScheme.surface.withOpacity(0.5),
                          child: Icon(
                            Icons.image_not_supported,
                            color: theme.colorScheme.onSurface.withOpacity(0.5),
                            size: 32,
                          ),
                        );
                      },
                    )
                  : Container(
                      color: theme.colorScheme.surface.withOpacity(0.5),
                      child: Icon(
                        Icons.image_not_supported,
                        color: theme.colorScheme.onSurface.withOpacity(0.5),
                        size: 32,
                      ),
                    ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      vision.title,
                      style: textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${NumberFormat.compact().format(vision.views)} views • ${_formatDate(vision.createdAt)}',
                      style: textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.monetization_on,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '\$${vision.likes.toStringAsFixed(2)} received',
                          style: textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.favorite,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${NumberFormat.compact().format(vision.likes)} likes',
                          style: textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Icon(
                          Icons.comment,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${NumberFormat.compact().format(vision.commentsCount ?? 0)} comments',
                          style: textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else if (difference.inDays < 30) {
      return '${(difference.inDays / 7).floor()} weeks ago';
    } else if (difference.inDays < 365) {
      return '${(difference.inDays / 30).floor()} months ago';
    } else {
      return '${(difference.inDays / 365).floor()} years ago';
    }
  }
}
