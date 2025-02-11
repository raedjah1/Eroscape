import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart' as standard_player;
import 'package:video_player_extra/video_player.dart' as vr_player;
import 'package:pov/widgets/buttons/SquaredIconTextButton.dart';

class CreatorVisionControls extends StatelessWidget {
  final dynamic controller; // Can be either standard or VR controller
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
  }) : assert(
          controller is standard_player.VideoPlayerController ||
              controller is vr_player.VideoPlayerController,
          'Controller must be either standard or VR video controller',
        );

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  Duration _getPosition(dynamic value) {
    if (value is standard_player.VideoPlayerValue) {
      return value.position;
    } else if (value is vr_player.VideoPlayerValue) {
      return value.position;
    }
    return Duration.zero;
  }

  Duration _getDuration(dynamic value) {
    if (value is standard_player.VideoPlayerValue) {
      return value.duration;
    } else if (value is vr_player.VideoPlayerValue) {
      return value.duration;
    }
    return Duration.zero;
  }

  bool _isPlaying(dynamic value) {
    if (value is standard_player.VideoPlayerValue) {
      return value.isPlaying;
    } else if (value is vr_player.VideoPlayerValue) {
      return value.isPlaying;
    }
    return false;
  }

  bool _isWithinRange(Duration position, RangeValues range) {
    return position.inSeconds >= range.start.round() &&
           position.inSeconds <= range.end.round();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, child) {
        if (value == null) return const SizedBox.shrink();
        
        final position = _getPosition(value);
        final duration = _getDuration(value);
        final isPlaying = _isPlaying(value);
        final range = initialRange ?? const RangeValues(15.0, 30.0);

        // Handle looping between selected times
        if (isPlaying && !_isWithinRange(position, range)) {
          // Only seek if we're outside the range and not already seeking
          WidgetsBinding.instance.addPostFrameCallback((_) {
            controller.seekTo(Duration(seconds: range.start.round()));
          });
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
                    onPressed: () {
                      final newPosition = position - const Duration(seconds: 10);
                      if (_isWithinRange(newPosition, range)) {
                        controller.seekTo(newPosition);
                      } else {
                        controller.seekTo(Duration(seconds: range.start.round()));
                      }
                    },
                    size: 60,
                  ),
                  const SizedBox(width: 48),

                  // Play/Pause button
                  SquareIconTextButton(
                    icon: Icon(
                      isPlaying ? Icons.pause : Icons.play_arrow,
                      color: Colors.white,
                      size: 40,
                    ),
                    text: isPlaying ? 'Pause' : 'Play',
                    onPressed: onPlayPause,
                    size: 72,
                    color: const Color(0x33FFFFFF),
                  ),
                  const SizedBox(width: 48),

                  // Forward 10 seconds
                  SquareIconTextButton(
                    icon: const Icon(Icons.forward_10_outlined, color: Colors.white, size: 32),
                    text: '10',
                    onPressed: () {
                      final newPosition = position + const Duration(seconds: 10);
                      if (_isWithinRange(newPosition, range)) {
                        controller.seekTo(newPosition);
                      } else {
                        controller.seekTo(Duration(seconds: range.start.round()));
                      }
                    },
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
                        _formatDuration(Duration(seconds: range.start.round())),
                        _formatDuration(Duration(seconds: range.end.round()))
                      ),
                      values: range,
                      activeColor: Theme.of(context).primaryColor,
                      inactiveColor: Theme.of(context).primaryColor.withOpacity(0.3),
                      onChanged: (RangeValues newValues) {
                        final selectionDuration = newValues.end - newValues.start;
                        if (selectionDuration >= 15 && selectionDuration <= 60) {
                          onRangeSelected?.call(
                            Duration(seconds: newValues.start.round()),
                            Duration(seconds: newValues.end.round())
                          );
                          // Ensure playback position is within new range
                          if (!_isWithinRange(position, newValues)) {
                            controller.seekTo(Duration(seconds: newValues.start.round()));
                          }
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
                        min: range.start,
                        max: range.end,
                        value: position.inSeconds.toDouble().clamp(
                          range.start,
                          range.end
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
                          _formatDuration(Duration(seconds: range.end.round())),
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