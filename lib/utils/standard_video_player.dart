import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class StandardVideoPlayer extends StatelessWidget {
  final VideoPlayerController controller;
  final Function(dynamic)? onError;

  const StandardVideoPlayer({
    super.key,
    required this.controller,
    this.onError,
  });

  @override
  Widget build(BuildContext context) {
    if (!controller.value.isInitialized) {
      return const SizedBox.shrink();
    }

    final isPortrait = controller.value.size.height > controller.value.size.width;
    final isLandscapeMode = MediaQuery.of(context).orientation == Orientation.landscape;

    // In landscape mode, always fill the screen
    if (isLandscapeMode) {
      return SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: controller.value.size.width,
            height: controller.value.size.height,
            child: VideoPlayer(controller),
          ),
        ),
      );
    }

    if (isPortrait) {
      return SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: controller.value.size.width,
            height: controller.value.size.height,
            child: VideoPlayer(controller),
          ),
        ),
      );
    } else {
      return Stack(
        children: [
          // Blurred background video
          SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: controller.value.size.width,
                height: controller.value.size.height,
                child: ClipRect(
                  child: ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                    child: VideoPlayer(controller),
                  ),
                ),
              ),
            ),
          ),
          // Main centered video
          Center(
            child: AspectRatio(
              aspectRatio: controller.value.aspectRatio,
              child: VideoPlayer(controller),
            ),
          ),
        ],
      );
    }
  }
}
