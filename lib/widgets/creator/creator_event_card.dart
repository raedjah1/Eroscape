import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pov/models/event.dart';
import 'package:pov/utils/image_utils.dart';

class CreatorEventCard extends StatelessWidget {
  final Event event;
  final VoidCallback? onTap;
  final VoidCallback? onCancel;

  const CreatorEventCard({
    super.key,
    required this.event,
    this.onTap,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return GestureDetector(
      onTap: onTap,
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
                child: ImageUtils.buildCachedNetworkImage(
                  imageUrl: event.thumbnail,
                  width: 128,
                  height: 128,
                  backgroundColor: theme.colorScheme.surfaceVariant,
                  errorWidget: Container(
                    color: theme.colorScheme.surfaceVariant,
                    child: Icon(
                      Icons.event,
                      size: 32,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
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
                      event.title,
                      style: textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('EEE, MMM d • HH:mm').format(event.startTime.toLocal()),
                      style: textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.event,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${event.remindMeCount ?? 0} reminders',
                          style: textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (event.creator != null)
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 10,
                            backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                            child: _buildAvatar(event.creator!.profilePicUrl),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              event.creator!.username ?? '',
                              style: textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            IconButton(
              icon: Icon(Icons.cancel, color: theme.colorScheme.error),
              onPressed: onCancel,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(String? profilePicUrl) {
    if (profilePicUrl == null || profilePicUrl.isEmpty) {
      return const Icon(Icons.person, color: Colors.white70, size: 12);
    }
    
    return ClipOval(
      child: CachedNetworkImage(
        imageUrl: profilePicUrl,
        fit: BoxFit.cover,
        width: 20,
        height: 20,
        errorWidget: (context, url, error) => 
          const Icon(Icons.person, color: Colors.white70, size: 12),
        placeholder: (context, url) => const Center(
          child: SizedBox(
            width: 10,
            height: 10,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white70),
            ),
          ),
        ),
      ),
    );
  }
}
