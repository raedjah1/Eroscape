import 'package:flutter/material.dart';
import 'package:video_player_extra/video_player_extra.dart' as vr_player;
import 'package:video_player/video_player.dart' as standard_player;
import 'package:pov/widgets/buttons/SquaredIconTextButton.dart';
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
    onSeek?.call(position);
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
                      if (!isAudioBuffering) {
                        _seekTo(position - const Duration(seconds: 10));
                      }
                    },
                    size: 60,
                  ),
                  const SizedBox(width: 48),

                  // Play/Pause button
                  SquareIconTextButton(
                    icon: Icon(
                      isAudioBuffering ? Icons.hourglass_empty : 
                      value.isPlaying ? Icons.pause : Icons.play_arrow,
                      color: Colors.white,
                      size: 40,
                    ),
                    text: isAudioBuffering ? 'Buffering' : 
                          value.isPlaying ? 'Pause' : 'Play',
                    onPressed: () {
                      if (!isAudioBuffering) {
                        onPlayPause();
                      }
                    },
                    size: 72,
                    color: const Color(0x33FFFFFF),
                  ),
                  const SizedBox(width: 48),

                  // Forward 10 seconds
                  SquareIconTextButton(
                    icon: const Icon(Icons.forward_10_outlined, color: Colors.white, size: 32),
                    text: '10',
                    onPressed: () {
                      if (!isAudioBuffering) {
                        _seekTo(position + const Duration(seconds: 10));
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
                    // Playback progress slider
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 4,
                        thumbColor: Colors.white,
                        activeTrackColor: isLive ? Colors.red : Colors.white,
                        inactiveTrackColor: Colors.white.withOpacity(0.3),
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                        overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                      ),
                      child: Slider(
                        value: (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0),
                        min: 0.0,
                        max: 1.0,
                        onChanged: (value) {
                          // Just update UI during drag, don't seek
                          if (controller is standard_player.VideoPlayerController) {
                            (controller as standard_player.VideoPlayerController)
                                .seekTo(Duration(milliseconds: (value * duration.inMilliseconds).round()));
                          } else if (controller is vr_player.VideoPlayerController) {
                            (controller as vr_player.VideoPlayerController)
                                .seekTo(Duration(milliseconds: (value * duration.inMilliseconds).round()));
                          }
                        },
                        onChangeEnd: isAudioBuffering ? null : (value) {
                          final newPosition = value * duration.inMilliseconds;
                          _seekTo(Duration(milliseconds: newPosition.round()));
                        },
                      ),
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
