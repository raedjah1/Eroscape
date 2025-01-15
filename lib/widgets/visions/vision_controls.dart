import 'package:flutter/material.dart';
import 'package:video_player_extra/video_player.dart';
import 'package:pov/widgets/buttons/SquaredIconTextButton.dart';

/// A widget that displays video playback controls including play/pause, seek, and progress bar
class VisionControls extends StatelessWidget {
  final VideoPlayerController controller;
  final VoidCallback onClose;
  final VoidCallback onPlayPause;
  final bool isLive;

  const VisionControls({
    super.key,
    required this.controller,
    required this.onClose,
    required this.onPlayPause,
    this.isLive = false,
  });

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return [if (duration.inHours > 0) hours, minutes, seconds].join(':');
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, VideoPlayerValue value, child) {
        final position = value.position;
        final duration = isLive
            ? const Duration(minutes: 15) // 15 minutes for live streams
            : value.duration;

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
                    // Custom progress bar
                    Stack(
                      children: [
                        // Background track
                        Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        // Progress track
                        FractionallySizedBox(
                          widthFactor: isLive
                              ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
                              : (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0),
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(
                              color: isLive ? Colors.red : Colors.white,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        // Slider for seeking
                        Transform.translate(
                          offset: const Offset(0, -10),
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 4,
                              activeTrackColor: Colors.transparent,
                              inactiveTrackColor: Colors.transparent,
                              thumbColor: Colors.white,
                              overlayColor: Colors.white.withOpacity(0.3),
                              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                              overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                            ),
                            child: Slider(
                              value: (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0),
                              min: 0.0,
                              max: 1.0,
                              onChanged: (value) {
                                final newPosition = value * duration.inMilliseconds;
                                controller.seekTo(Duration(milliseconds: newPosition.round()));
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Time indicators
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isLive ? '-${_formatDuration(duration - position)}' : _formatDuration(position),
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                        ),
                        Text(
                          isLive ? 'LIVE' : _formatDuration(duration),
                          style: TextStyle(
                            color: isLive ? Colors.red : Colors.white,
                            fontSize: 14,
                            fontWeight: isLive ? FontWeight.bold : FontWeight.normal,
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
