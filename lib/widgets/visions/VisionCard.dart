import 'package:flutter/material.dart';
import 'package:pov/models/visions.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:pov/widgets/creator/creator_info_item.dart';
import 'package:pov/themes/constants.dart';
import 'package:video_player/video_player.dart';
import 'dart:async';
import 'package:visibility_detector/visibility_detector.dart';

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
  bool _isPreviewPlaying = false;
  Timer? _previewTimer;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  bool _isVisible = false;

  // int _getMediaFormat(String aspectRatio, String stereoMapping) {
  //   if (aspectRatio == 'VR180') {
  //     return stereoMapping == 'Side By Side'
  //         ? MediaFormat.VR3D180_SBS
  //         : stereoMapping == 'Top Bottom'
  //             ? MediaFormat.VR3D180_OU
  //             : MediaFormat.VR2D180;
  //   } else if (aspectRatio == 'VR360') {
  //     return stereoMapping == 'Side By Side'
  //         ? MediaFormat.VR3D360_SBS
  //         : stereoMapping == 'Top Bottom'
  //             ? MediaFormat.VR3D360_OU
  //             : MediaFormat.VR2D360;
  //   }
  //   return MediaFormat.STANDARD;
  // }

  @override
  void initState() {
    super.initState();
    _initializeFadeAnimation();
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
    if (_controller != null || widget.vision.url.isEmpty || !mounted) return;

    // final mediaFormat = _getMediaFormat(
    //   widget.vision.aspectRatio ?? '',
    //   widget.vision.stereoMapping ?? '',
    // );

    _controller = VideoPlayerController.network(
      widget.vision.url,
      videoPlayerOptions: VideoPlayerOptions(
        mixWithOthers: true,
        // mediaFormat: mediaFormat,
      ),
    );

    try {
      await _controller!.initialize();
      if (mounted) {
        setState(() {
          _isPreviewPlaying = true;
        });
        _fadeController.forward();
        await _controller!.play();
        _controller!.setVolume(0.0);
        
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
        _isPreviewPlaying = false;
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
    
    final thumbnailUrl = widget.vision.thumbnail.isNotEmpty == true 
        ? widget.vision.thumbnail
        : defaultThumbnailUrl;

    return VisibilityDetector(
      key: Key('vision-card-${widget.vision.pk}'),
      onVisibilityChanged: _onVisibilityChanged,
      child: Card(
        elevation: 0,
        color: theme.colorScheme.surface.withOpacity(0.8),
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: InkWell(
          onTap: widget.onPressed,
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
                        ],
                      ),
                    ),
                  ),
                  if (widget.vision.live)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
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
                    ),
                  if (widget.vision.aspectRatio == 'VR180' || widget.vision.aspectRatio == 'VR360')
                    Positioned(
                      top: 8,
                      right: widget.vision.live ? 64 : 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.blue,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'VR',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.remove_red_eye,
                              size: 14, color: Colors.white),
                          const SizedBox(width: 4),
                          Text(
                            _formatViews(widget.vision.views),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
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
                      widget.vision.title.isNotEmpty ? widget.vision.title : 'Untitled Vision',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (widget.showFullDetails && widget.vision.creator != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${_formatViews(widget.vision.views)} views • ${_getTimeAgo(widget.vision.createdAt)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                      const SizedBox(height: 8),
                      CreatorInfoItem(
                        creator: widget.vision.creator!,
                        isHost: false,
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
}
