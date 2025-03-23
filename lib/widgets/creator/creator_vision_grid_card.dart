import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:pov/models/visions.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:pov/screens/spectator_screens/watch_single_vision_page.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/VisionProvider.dart';

class CreatorVisionGridCard extends StatelessWidget {
  final Vision vision;

  const CreatorVisionGridCard({
    super.key,
    required this.vision
  });

  bool get _canWatch => vision.status == 'live' || vision.status == 'vod';

  void _showDeleteConfirmation(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          backgroundColor: colorScheme.surface,
          elevation: 8,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon header
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: colorScheme.error.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.delete_forever_rounded,
                    color: colorScheme.error,
                    size: 40,
                  ),
                ),
                
                const SizedBox(height: 20),
                
                // Title
                Text(
                  'Delete POV',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Message
                Text(
                  'Are you sure you want to delete this POV?',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colorScheme.onSurface.withOpacity(0.8),
                  ),
                ),
                
                const SizedBox(height: 20),
                
                // Warning box
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: colorScheme.error.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: colorScheme.error.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 24,
                        color: colorScheme.error,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'This action cannot be undone.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 28),
                
                // Action buttons
                Row(
                  children: [
                    // Cancel button
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          foregroundColor: colorScheme.onSurface,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: colorScheme.outline.withOpacity(0.5),
                              width: 1,
                            ),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                    
                    const SizedBox(width: 16),
                    
                    // Delete button
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.red.shade800,
                            width: 2,
                          ),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () async {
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
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              child: Center(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.delete_outline,
                                      color: Colors.red.shade800,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Delete',
                                      style: TextStyle(
                                        color: Colors.red.shade800,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Thumbnail section
                    AspectRatio(
                      aspectRatio: 16/9,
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
                            
                          // Status chip overlay
                          Positioned(
                            top: 8,
                            left: 8,
                            child: _buildStatusChip(context, vision.status),
                          ),
                          
                          // Delete button overlay
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Material(
                              color: Colors.black.withOpacity(0.5),
                              shape: const CircleBorder(),
                              child: InkWell(
                                onTap: vision.isDeleting ? null : () => _showDeleteConfirmation(context),
                                customBorder: const CircleBorder(),
                                child: Padding(
                                  padding: const EdgeInsets.all(6.0),
                                  child: Icon(
                                    Icons.delete_outline,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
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
                          children: [
                            // Title
                            Text(
                              vision.title,
                              style: textTheme.titleSmall?.copyWith(
                                color: colorScheme.onSurface,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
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
                            
                            const SizedBox(height: 4),
                            
                            // Views and date
                            Text(
                              '${NumberFormat.compact().format(vision.views)} views',
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurface.withOpacity(0.6),
                                fontSize: 11,
                                fontFamilyFallback: [
                                  'Apple Color Emoji',
                                  'Segoe UI Emoji',
                                  'Noto Color Emoji',
                                  'Android Emoji',
                                  'EmojiSymbols'
                                ],
                              ),
                            ),
                            
                            const Spacer(),
                            
                            // Stats
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // Likes
                                Row(
                                  children: [
                                    Icon(
                                      Icons.favorite,
                                      size: 14,
                                      color: colorScheme.primary,
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      NumberFormat.compact().format(vision.likes),
                                      style: textTheme.bodySmall?.copyWith(
                                        color: colorScheme.onSurface,
                                        fontSize: 11,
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
                                
                                // Tips
                                Row(
                                  children: [
                                    SvgPicture.asset(
                                      'assets/icons/pov_coin.svg', 
                                      width: 14, 
                                      height: 14
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      vision.tipsReceived?.toStringAsFixed(1) ?? '0',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: colorScheme.primary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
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
                          ],
                        ),
                      ),
                    ),
                  ],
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
                          const CircularProgressIndicator(strokeWidth: 2),
                          const SizedBox(height: 8),
                          Text(
                            'Deleting...',
                            style: textTheme.bodySmall?.copyWith(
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
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: chipColor,
        borderRadius: BorderRadius.circular(12),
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
} 