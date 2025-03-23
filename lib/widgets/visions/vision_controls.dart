import 'package:flutter/material.dart';
import 'package:video_player_extra/video_player_extra.dart' as vr_player;
import 'package:video_player/video_player.dart' as standard_player;
import 'package:pov/widgets/buttons/SquareIconTextButton.dart';
import 'package:just_audio/just_audio.dart';

/// A widget that displays video playback controls including play/pause, seek, and progress bar
class VisionControls extends StatelessWidget {
  final dynamic controller;
  final VoidCallback onClose;
  final bool isLive;
  final VoidCallback onPlayPause;
  final bool showFullscreenButton;
  final AudioPlayer? audioPlayer;
  final Function(Duration)? onSeek;
  final bool isAudioBuffering;

  const VisionControls({
    super.key,
    required this.controller,
    required this.onClose,
    required this.isLive,
    required this.onPlayPause,
    this.showFullscreenButton = true,
    this.audioPlayer,
    this.onSeek,
    this.isAudioBuffering = false,
  });

  bool get isPlaying {
    if (controller is standard_player.VideoPlayerController) {
      return (controller as standard_player.VideoPlayerController).value.isPlaying;
    } else if (controller is vr_player.VideoPlayerController) {
      return (controller as vr_player.VideoPlayerController).value.isPlaying;
    }
    return false;
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return [if (duration.inHours > 0) hours, minutes, seconds].join(':');
  }

  void _seekTo(Duration position) {
    // If onSeek callback is provided, use it
    if (onSeek != null) {
      onSeek!(position);
      return;
    }
    
    // Otherwise, directly seek using the controller
    if (controller is standard_player.VideoPlayerController) {
      (controller as standard_player.VideoPlayerController).seekTo(position);
    } else if (controller is vr_player.VideoPlayerController) {
      (controller as vr_player.VideoPlayerController).seekTo(position);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, dynamic value, child) {
        final position = value.position;
        final duration = isLive
            ? const Duration(minutes: 15) // 15 minutes for live streams
            : value.duration;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Progress bar and time
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                children: [
                  // Time indicators
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isLive ? '-${_formatDuration(duration - position)}' : _formatDuration(position),
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                      ),
                      Text(
                        isLive ? 'LIVE' : _formatDuration(duration),
                        style: TextStyle(
                          color: isLive ? Colors.red : Colors.white,
                          fontSize: 12,
                          fontWeight: isLive ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  // Playback progress slider
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 2,
                      thumbColor: Colors.white,
                      activeTrackColor: isLive ? Colors.red : Theme.of(context).colorScheme.primary,
                      inactiveTrackColor: Colors.white.withOpacity(0.3),
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 4),
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 8),
                    ),
                    child: Slider(
                      value: position.inMilliseconds > 0 && duration.inMilliseconds > 0 
                        ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0) 
                        : 0.0,
                      min: 0.0,
                      max: 1.0,
                      onChanged: isLive ? null : (value) {
                        // Just update UI during drag, don't seek
                      },
                      onChangeEnd: isLive || isAudioBuffering ? null : (value) {
                        final newPosition = Duration(milliseconds: (value * duration.inMilliseconds).round());
                        _seekTo(newPosition);
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Play controls row
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Back 10 seconds
                IconButton(
                  icon: const Icon(Icons.replay_10_outlined, color: Colors.white, size: 24),
                  onPressed: isLive || isAudioBuffering ? null : () {
                    final newPosition = position - const Duration(seconds: 10);
                    // Ensure we don't go below 0
                    _seekTo(newPosition.inMilliseconds < 0 ? Duration.zero : newPosition);
                  },
                ),
                const SizedBox(width: 16),

                // Play/Pause button
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: Icon(
                      isAudioBuffering ? Icons.hourglass_empty : 
                      value.isPlaying ? Icons.pause : Icons.play_arrow,
                      color: Colors.white,
                      size: 28,
                    ),
                    onPressed: () {
                      if (!isAudioBuffering) {
                        onPlayPause();
                      }
                    },
                  ),
                ),
                const SizedBox(width: 16),

                // Forward 10 seconds
                IconButton(
                  icon: const Icon(Icons.forward_10_outlined, color: Colors.white, size: 24),
                  onPressed: isLive || isAudioBuffering ? null : () {
                    final newPosition = position + const Duration(seconds: 10);
                    // Ensure we don't go beyond duration
                    _seekTo(newPosition > duration ? duration : newPosition);
                  },
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
