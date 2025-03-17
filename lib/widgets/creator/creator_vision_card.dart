import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:pov/models/visions.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:pov/screens/spectator_screens/watch_single_vision_page.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/VisionProvider.dart';

class CreatorVisionCard extends StatelessWidget {
  final Vision vision;

  const CreatorVisionCard({
    super.key,
    required this.vision
  });

  bool get _canWatch => vision.status == 'live' || vision.status == 'vod';

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete POV'),
          content: const Text('Are you sure you want to delete this POV? This action cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                final visionProvider = Provider.of<VisionProvider>(context, listen: false);
                Navigator.pop(context);
                
                final success = await visionProvider.deleteVision(vision);
                
                if (!success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Failed to delete POV. Please try again.'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('POV deleted successfully.'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return GestureDetector(
      onTap: () {
        if (_canWatch) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => WatchSingleVisionPage(
                vision: vision,
                isCreator: true,
              ),
            ),
          );
        } else {
          // Show a message for content that can't be watched
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('This POV is not available for viewing (${vision.status.replaceAll('_', ' ')})'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
      child: Opacity(
        opacity: _canWatch ? 1.0 : 0.8,  // Slightly dim non-watchable content
        child: Stack(
          children: [
            Container(
              height: 120,
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.horizontal(left: Radius.circular(8)),
                        child: SizedBox(
                          width: 120,
                          height: double.infinity,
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
                      // Show play indicator only for watchable content
                      if (_canWatch)
                        Positioned.fill(
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.5),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.play_arrow,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  vision.title,
                                  style: textTheme.titleSmall?.copyWith(
                                    color: theme.colorScheme.onSurface,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 20,
                                  color: Colors.red,
                                ),
                                onPressed: vision.isDeleting ? null : () => _showDeleteConfirmation(context),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                splashRadius: 20,
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          _buildStatusChip(context, vision.status),
                          const SizedBox(height: 2),
                          Text(
                            '${NumberFormat.compact().format(vision.views)} views • ${_formatDate(vision.createdAt)}',
                            style: textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface.withOpacity(0.6),
                            ),
                          ),
                          const Spacer(),
                          Row(
                            children: [
                              SvgPicture.asset('assets/icons/pov_coin.svg', width: 16, height: 16),
                              const SizedBox(width: 4),
                              Text(
                                '${vision.tipsReceived?.toStringAsFixed(2) ?? '0.00'} received',
                                style: textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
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
                                '${NumberFormat.compact().format(vision.commentCount)} comments',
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
            if (vision.isDeleting)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          'Deleting...',
                          style: textTheme.bodyMedium?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(BuildContext context, String status) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    
    // Define status colors and icons
    Color chipColor;
    IconData statusIcon;
    Color textColor = Colors.white;
    
    switch (status) {
      case 'completed':
        chipColor = Colors.green;
        statusIcon = Icons.check_circle;
        break;
      case 'uploading':
        chipColor = Colors.amber;
        statusIcon = Icons.upload;
        break;
      case 'transcoding':
        chipColor = Colors.purple;
        statusIcon = Icons.transform;
        break;
      case 'draft':
        chipColor = Colors.grey;
        statusIcon = Icons.edit;
        break;
      case 'cancelled':
        chipColor = Colors.red.shade800;
        statusIcon = Icons.cancel;
        break;
      case 'failed':
        chipColor = Colors.red;
        statusIcon = Icons.error;
        break;
      case 'live':
        chipColor = Colors.green.shade700;
        statusIcon = Icons.public;
        break;
      case 'pending_upload':
        chipColor = Colors.orange;
        statusIcon = Icons.cloud_upload;
        break;
      case 'live_failed':
        chipColor = Colors.red.shade300;
        statusIcon = Icons.warning;
        break;
      case 'pending_live':
        chipColor = Colors.blue;
        statusIcon = Icons.pending;
        break;
      case 'vod':
        chipColor = Colors.indigo;
        statusIcon = Icons.video_library;
        break;
      default:
        chipColor = Colors.grey;
        statusIcon = Icons.help_outline;
    }
    
    // Format status text for display
    String displayStatus = status.replaceAll('_', ' ')
        .split(' ')
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: chipColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            statusIcon,
            size: 10,
            color: textColor,
          ),
          const SizedBox(width: 2),
          Text(
            displayStatus,
            style: textTheme.labelSmall?.copyWith(
              color: textColor,
              fontWeight: FontWeight.bold,
              fontSize: 9,
            ),
          ),
        ],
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
