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
    final colorScheme = theme.colorScheme;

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
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: colorScheme.shadow.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Thumbnail section with fixed width
                      SizedBox(
                        width: 120,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            // Thumbnail image
                            vision.thumbnail.startsWith('http')
                              ? CachedNetworkImage(
                                  imageUrl: vision.thumbnail,
                                  fit: BoxFit.cover,
                                  errorWidget: (context, url, error) {
                                    return Container(
                                      color: colorScheme.surfaceVariant,
                                      child: Icon(
                                        Icons.image_not_supported,
                                        color: colorScheme.onSurfaceVariant,
                                        size: 32,
                                      ),
                                    );
                                  },
                                )
                              : Container(
                                  color: colorScheme.surfaceVariant,
                                  child: Icon(
                                    Icons.image_not_supported,
                                    color: colorScheme.onSurfaceVariant,
                                    size: 32,
                                  ),
                                ),
                            
                            // Play button overlay
                            if (_canWatch)
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.5),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.play_arrow,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      
                      // Content section
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Top row: Title and delete button
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      vision.title,
                                      style: textTheme.titleSmall?.copyWith(
                                        color: colorScheme.onSurface,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        fontFamilyFallback: [
                                          'Apple Color Emoji',
                                          'Segoe UI Emoji',
                                          'Noto Color Emoji',
                                          'Android Emoji',
                                          'EmojiSymbols'
                                        ],
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: vision.isDeleting ? null : () => _showDeleteConfirmation(context),
                                      borderRadius: BorderRadius.circular(16),
                                      child: Padding(
                                        padding: const EdgeInsets.all(4.0),
                                        child: Icon(
                                          Icons.delete_outline,
                                          size: 20,
                                          color: Colors.red,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              
                              const SizedBox(height: 6),
                              
                              // Status chip
                              _buildStatusChip(context, vision.status),
                              
                              const SizedBox(height: 6),
                              
                              // Views and date
                              Text(
                                '${NumberFormat.compact().format(vision.views)} views • ${_formatDate(vision.createdAt)}',
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurface.withOpacity(0.6),
                                  fontSize: 12,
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
                              
                              // Tips received
                              Row(
                                children: [
                                  SvgPicture.asset('assets/icons/pov_coin.svg', width: 16, height: 16),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${vision.tipsReceived?.toStringAsFixed(2) ?? '0.00'} received',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colorScheme.primary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      fontFamilyFallback: [
                                        'Apple Color Emoji',
                                        'Segoe UI Emoji',
                                        'Noto Color Emoji',
                                        'Android Emoji',
                                        'EmojiSymbols'
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              
                              const SizedBox(height: 4),
                              
                              // Engagement stats
                              Row(
                                children: [
                                  Icon(
                                    Icons.favorite,
                                    size: 16,
                                    color: colorScheme.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    NumberFormat.compact().format(vision.likes),
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurface,
                                      fontSize: 12,
                                      fontFamilyFallback: [
                                        'Apple Color Emoji',
                                        'Segoe UI Emoji',
                                        'Noto Color Emoji',
                                        'Android Emoji',
                                        'EmojiSymbols'
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Icon(
                                    Icons.comment,
                                    size: 16,
                                    color: colorScheme.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    NumberFormat.compact().format(vision.commentCount),
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurface,
                                      fontSize: 12,
                                      fontFamilyFallback: [
                                        'Apple Color Emoji',
                                        'Segoe UI Emoji',
                                        'Noto Color Emoji',
                                        'Android Emoji',
                                        'EmojiSymbols'
                                      ],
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
              ),
            ),
            
            // Deleting overlay
            if (vision.isDeleting)
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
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
                              fontFamilyFallback: [
                                'Apple Color Emoji',
                                'Segoe UI Emoji',
                                'Noto Color Emoji',
                                'Android Emoji',
                                'EmojiSymbols'
                              ],
                            ),
                          ),
                        ],
                      ),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: chipColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            statusIcon,
            size: 12,
            color: textColor,
          ),
          const SizedBox(width: 4),
          Text(
            displayStatus,
            style: textTheme.labelSmall?.copyWith(
              color: textColor,
              fontWeight: FontWeight.bold,
              fontSize: 10,
              letterSpacing: 0.3,
              fontFamilyFallback: [
                'Apple Color Emoji',
                'Segoe UI Emoji',
                'Noto Color Emoji',
                'Android Emoji',
                'EmojiSymbols'
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays < 1) {
      if (difference.inHours < 1) {
        return '${difference.inMinutes} min ago';
      }
      return '${difference.inHours} hours ago';
    } else if (difference.inDays < 7) {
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
