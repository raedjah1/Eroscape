import 'package:flutter/material.dart';
import 'package:video_player_extra/video_player.dart';
import 'package:pov/widgets/buttons/SquaredIconTextButton.dart';

class CreatorVisionControls extends StatelessWidget {
  final VideoPlayerController controller;
  final VoidCallback onClose;
  final VoidCallback onPlayPause;
  final Function(Duration start, Duration end)? onRangeSelected;
  final RangeValues? initialRange;

  const CreatorVisionControls({
    super.key,
    required this.controller,
    required this.onClose,
    required this.onPlayPause,
    this.onRangeSelected,
    this.initialRange,
  });

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, VideoPlayerValue value, child) {
        final position = value.position;
        final duration = value.duration;

        // Handle looping between selected times
        if (value.isPlaying && 
            position.inSeconds >= (initialRange?.end ?? 30).round()) {
          controller.seekTo(Duration(seconds: (initialRange?.start ?? 15).round()));
        }

        return Container(
          color: Colors.black54,
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Play controls row
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Back 10 seconds
                  SquareIconTextButton(
                    icon: const Icon(Icons.replay_10_outlined, color: Colors.white, size: 32),
                    text: '10',
                    onPressed: () => controller.seekTo(position - const Duration(seconds: 10)),
                    size: 60,
                  ),
                  const SizedBox(width: 48),

                  // Play/Pause button
                  SquareIconTextButton(
                    icon: Icon(
                      value.isPlaying ? Icons.pause : Icons.play_arrow,
                      color: Colors.white,
                      size: 40,
                    ),
                    text: value.isPlaying ? 'Pause' : 'Play',
                    onPressed: onPlayPause,
                    size: 72,
                    color: const Color(0x33FFFFFF),
                  ),
                  const SizedBox(width: 48),

                  // Forward 10 seconds
                  SquareIconTextButton(
                    icon: const Icon(Icons.forward_10_outlined, color: Colors.white, size: 32),
                    text: '10',
                    onPressed: () => controller.seekTo(position + const Duration(seconds: 10)),
                    size: 60,
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Progress bar and time
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    // Range selection slider
                    RangeSlider(
                      min: 0.0,
                      max: duration.inSeconds.toDouble(),
                      divisions: duration.inSeconds,
                      labels: RangeLabels(
                        _formatDuration(Duration(seconds: initialRange?.start.round() ?? 15)),
                        _formatDuration(Duration(seconds: initialRange?.end.round() ?? 30))
                      ),
                      values: initialRange ?? const RangeValues(15.0, 30.0),
                      activeColor: Theme.of(context).primaryColor,
                      inactiveColor: Theme.of(context).primaryColor.withOpacity(0.3),
                      onChanged: (RangeValues newValues) {
                        final selectionDuration = newValues.end - newValues.start;
                        if (selectionDuration >= 15 && selectionDuration <= 60) {
                          onRangeSelected?.call(
                            Duration(seconds: newValues.start.round()),
                            Duration(seconds: newValues.end.round())
                          );
                          controller.seekTo(Duration(seconds: newValues.start.round()));
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Playback progress slider
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 4,
                        thumbColor: Colors.white,
                        activeTrackColor: Colors.white,
                        inactiveTrackColor: Colors.white.withOpacity(0.3),
                      ),
                      child: Slider(
                        min: (initialRange?.start ?? 15).toDouble(),
                        max: (initialRange?.end ?? 30).toDouble(),
                        value: position.inSeconds.toDouble().clamp(
                          (initialRange?.start ?? 15).toDouble(),
                          (initialRange?.end ?? 30).toDouble()
                        ),
                        onChanged: (value) {
                          controller.seekTo(Duration(seconds: value.round()));
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    
                    // Time indicators
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _formatDuration(position),
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                        ),
                        Text(
                          _formatDuration(Duration(seconds: (initialRange?.end ?? 30).round())),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
} 