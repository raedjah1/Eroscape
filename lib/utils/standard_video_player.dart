import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class StandardVideoPlayer extends StatefulWidget {
  final VideoPlayerController controller;
  final Function(dynamic)? onError;

  const  StandardVideoPlayer({
    super.key,
    required this.controller,
    this.onError,
  });

  @override
  State<StandardVideoPlayer> createState() => _StandardVideoPlayerState();
}

class _StandardVideoPlayerState extends State<StandardVideoPlayer> {
  @override
  void initState() {
    super.initState();
    print('initState StandardVideoPlayer');
    
    // Add error listener to controller
    widget.controller.addListener(_handleControllerUpdate);
  }
  
  void _handleControllerUpdate() {
    // Check for errors
    if (mounted && widget.controller.value.hasError && widget.onError != null) {
      widget.onError!(widget.controller.value.errorDescription);
    }
  }
  
  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerUpdate);
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    if (!widget.controller.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      );
    }

    final isPortrait = widget.controller.value.size.height > widget.controller.value.size.width;
    final isLandscapeMode = MediaQuery.of(context).orientation == Orientation.landscape;

    // In landscape mode, always fill the screen
    if (isLandscapeMode) {
      return Stack(
        children: [
          SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: widget.controller.value.size.width,
                height: widget.controller.value.size.height,
                child: VideoPlayer(widget.controller),
              ),
            ),
          ),
          // Buffering indicator
          if (widget.controller.value.isBuffering)
            const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
        ],
      );
    }

    if (isPortrait) {
      return Stack(
        children: [
          SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: widget.controller.value.size.width,
                height: widget.controller.value.size.height,
                child: VideoPlayer(widget.controller),
              ),
            ),
          ),
          // Buffering indicator
          if (widget.controller.value.isBuffering)
            const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
        ],
      );
    } else {
      return Stack(
        children: [
          // Blurred background video
          SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: widget.controller.value.size.width,
                height: widget.controller.value.size.height,
                child: ClipRect(
                  child: ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                    child: VideoPlayer(widget.controller),
                  ),
                ),
              ),
            ),
          ),
          // Main centered video
          Center(
            child: AspectRatio(
              aspectRatio: widget.controller.value.aspectRatio,
              child: VideoPlayer(widget.controller),
            ),
          ),
          // Buffering indicator
          if (widget.controller.value.isBuffering)
            const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
        ],
      );
    }
  }
}
