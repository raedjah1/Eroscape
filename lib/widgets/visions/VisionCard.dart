import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:pov/models/visions.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:pov/widgets/creator/creator_info_item.dart';
import 'package:pov/themes/constants.dart';
import 'package:video_player/video_player.dart';
import 'dart:async';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:pov/widgets/bottomsheets/subscribtionbottomsheet.dart';
import 'package:pov/widgets/bottomsheets/purchase_payperview_bottomsheet.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/VisionProvider.dart';

class VisionCard extends StatefulWidget {
  final Vision vision;
  final VoidCallback onPressed;
  final bool showFullDetails;

  const VisionCard({
    super.key,
    required this.vision,
    required this.onPressed,
    this.showFullDetails = true,
  });

  @override
  State<VisionCard> createState() => _VisionCardState();
}

class _VisionCardState extends State<VisionCard> with SingleTickerProviderStateMixin {
  VideoPlayerController? _controller;
  Timer? _previewTimer;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  bool _isVisible = false;
  Vision? _currentVision;

  @override
  void initState() {
    super.initState();
    _initializeFadeAnimation();
    _currentVision = widget.vision;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Watch for vision updates in the provider
    final visionProvider = Provider.of<VisionProvider>(context, listen: true);
    final updatedVision = visionProvider.getVisionFromAllLists(_currentVision?.pk ?? widget.vision.pk);
    if (updatedVision != null && updatedVision != _currentVision) {
      setState(() {
        _currentVision = updatedVision;
      });
    }
  }

  void _initializeFadeAnimation() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    ));
  }

  void _onVisibilityChanged(VisibilityInfo info) {
    final visibleFraction = info.visibleFraction;
    
    if (visibleFraction > 0.7) {  // Card is mostly visible
      if (!_isVisible) {
        _isVisible = true;
        _initializeVideoPreview();
      }
    } else {
      if (_isVisible) {
        _isVisible = false;
        _stopPreview();
      }
    }
  }

  Future<void> _initializeVideoPreview() async {
    if (_controller != null || (widget.vision.url.isEmpty && widget.vision.storyNodes == null) || !mounted) return;

    _controller = VideoPlayerController.network(
      (widget.vision.storyNodes != null && widget.vision.storyNodes!.isNotEmpty) ? widget.vision.storyNodes![0].videoUrl! : widget.vision.url,
      videoPlayerOptions: VideoPlayerOptions(
        mixWithOthers: true,
        // mediaFormat: mediaFormat,
      ),
    );

    try {
      await _controller!.initialize();
      if (mounted) {
        setState(() {
        });
        _fadeController.forward();
        await _controller!.setVolume(0.0);
        await _controller!.play();
        
        // Start preview timer
        _previewTimer = Timer(const Duration(seconds: 15), () {
          _stopPreview();
        });
      }
    } catch (e) {
      debugPrint('Error initializing video preview: $e');
      _cleanupVideoController();
    }
  }

  void _stopPreview() {
    if (!mounted) return;
    
    _fadeController.reverse().then((_) {
      setState(() {
      });
      _cleanupVideoController();
    });
  }

  void _cleanupVideoController() {
    _controller?.pause();
    _controller?.dispose();
    _controller = null;
    _previewTimer?.cancel();
    _previewTimer = null;
    if (mounted) {
      _fadeController.reset();
    }
  }

  @override
  void dispose() {
    _cleanupVideoController();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vision = _currentVision ?? widget.vision;
    
    final thumbnailUrl = vision.thumbnail.isNotEmpty == true 
        ? vision.thumbnail
        : defaultThumbnailUrl;

    return VisibilityDetector(
      key: Key('vision-card-${vision.pk}'),
      onVisibilityChanged: _onVisibilityChanged,
      child: Card(
        elevation: 0,
        color: theme.colorScheme.surface.withOpacity(0.8),
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: InkWell(
          onTap: () async {
            if (vision.isLocked && vision.creator != null) {
              if (vision.ppvPrice != null && vision.ppvPrice! > 0) {
                final result = await showModalBottomSheet<bool>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (context) => PurchasePayPerViewBottomSheet(
                    vision: vision,
                  ),
                );

                if (result == true) {
                  setState(() {
                    _currentVision!.isLocked = false;
                  });
                }
                
                // If purchase was successful, refresh the vision data
                if (result == true && mounted) {
                  widget.onPressed(); // Open the vision if purchase was successful

                  final visionProvider = Provider.of<VisionProvider>(context, listen: false);

                  try {
                    final visionInfo = await visionProvider.getVisionInfo(vision.pk);

                    if (visionInfo.containsKey('error')) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(visionInfo['message'] ?? 'Failed to refresh vision data'),
                            backgroundColor: Theme.of(context).colorScheme.error,
                          ),
                        );
                      }
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error refreshing vision data: $e'),
                          backgroundColor: Theme.of(context).colorScheme.error,
                        ),
                      );
                    }
                  }
                }
              } else {
                final result = await showModalBottomSheet<bool>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (context) => SubscriptionBottomSheet(
                    creditCost: vision.creator?.subscriptionPrice.toInt() ?? 0,
                    creatorId: vision.creator!.pk,
                  ),
                );
                
                if (result == true) {
                  setState(() {
                    _currentVision!.isLocked = false;
                  });
                  
                  // Open the vision if subscription was successful
                  if (mounted) {
                    widget.onPressed();
                    
                    // Refresh the vision data through the provider
                    final visionProvider = Provider.of<VisionProvider>(context, listen: false);
                    try {
                      // Update visions after subscription to ensure cards display correctly
                      await visionProvider.updateVisionAfterPurchase(vision.pk);
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Error refreshing vision data: $e'),
                            backgroundColor: Theme.of(context).colorScheme.error,
                          ),
                        );
                      }
                    }
                  }
                }
              }
            } else {
              widget.onPressed();
            }
          },
          borderRadius: BorderRadius.circular(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Thumbnail Image
                          CachedNetworkImage(
                            imageUrl: thumbnailUrl,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: theme.colorScheme.surfaceContainerHighest,
                            ),
                            errorWidget: (context, url, error) => CachedNetworkImage(
                              imageUrl: defaultThumbnailUrl,
                              fit: BoxFit.cover,
                              errorWidget: (context, url, error) => Container(
                                color: theme.colorScheme.surfaceContainerHighest,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.video_library,
                                      size: 40,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'No thumbnail',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          // Video Preview
                          if (_controller != null && _controller!.value.isInitialized)
                            FadeTransition(
                              opacity: _fadeAnimation,
                              child: VideoPlayer(_controller!),
                            ),
                          
                          // Duration indicator at bottom right
                          Positioned(
                            bottom: 8,
                            right: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.7),
                                borderRadius: BorderRadius.circular(4),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.schedule,
                                    color: Colors.white,
                                    size: 12,
                                  ),
                                  const SizedBox(width: 4),
                                  if (vision.duration > 0)
                                    Text(
                                      _formatDuration(vision.duration),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Top right indicators
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (vision.aspectRatio == 'VR180' || vision.aspectRatio == 'VR360')
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: vision.aspectRatio == 'VR180' 
                                  ? [
                                    const Color(0xFF2196F3), // Modern blue
                                    const Color(0xFF0D47A1), // Deeper blue
                                  ]
                                  : [
                                    const Color(0xFF009688), // Teal
                                    const Color(0xFF00695C), // Deeper teal
                                  ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(6),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              vision.aspectRatio == 'VR180' ? '180' : '360',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        if (vision.aspectRatio == 'VR180' || vision.aspectRatio == 'VR360')
                          const SizedBox(width: 8),
                        if (vision.isInteractive)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF9C27B0), // Purple
                                  Color(0xFF7B1FA2), // Deeper purple
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(6),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SvgPicture.asset(
                                  'assets/icons/creator/create_vision_interactive.svg',
                                  width: 14,
                                  height: 14,
                                  colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
                                ),
                                const SizedBox(width: 4),
                                const Text(
                                  'INTERACTIVE',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (vision.isInteractive && vision.live)
                          const SizedBox(width: 8),
                        if (vision.live)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'LIVE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        if (vision.isLocked)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.lock,
                                  color: Colors.white,
                                  size: 16,
                                ),
                                if (vision.ppvPrice != null && vision.ppvPrice! > 0) ...[
                                  const SizedBox(width: 4),
                                  Text(
                                    '${vision.ppvPrice?.toInt() ?? 0}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  SvgPicture.asset(
                                    'assets/icons/pov_coin.svg',
                                    width: 18,
                                    height: 18,
                                  ),
                                ],
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  // View counter at top left
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(4),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.remove_red_eye,
                              size: 14, color: Colors.white),
                          const SizedBox(width: 4),
                          Text(
                            _formatViews(vision.views),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vision.title.isNotEmpty ? vision.title : 'Untitled Vision',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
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
                    if (widget.showFullDetails && vision.creator != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: CreatorInfoItem(
                              creator: vision.creator!,
                              isHost: false,
                            ),
                          ),
                          if (widget.showFullDetails)
                            Text(
                              _getTimeAgo(vision.createdAt),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface.withOpacity(0.7),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatViews(int views) {
    if (views >= 1000000) {
      return '${(views / 1000000).toStringAsFixed(1)}M';
    } else if (views >= 1000) {
      return '${(views / 1000).toStringAsFixed(1)}K';
    }
    return views.toString();
  }

  String _getTimeAgo(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);
    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()}y ago';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()}mo ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  String _formatDuration(int seconds) {
    final Duration duration = Duration(seconds: seconds);
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    if (duration.inHours > 0) {
      return '${duration.inHours}:$twoDigitMinutes:$twoDigitSeconds';
    }
    return '$twoDigitMinutes:$twoDigitSeconds';
  }
}
