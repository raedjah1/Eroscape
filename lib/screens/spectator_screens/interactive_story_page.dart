import 'dart:async';
import 'package:flutter/material.dart';
import 'dart:io';
import 'package:pov/models/poll.dart';
import 'package:pov/themes/constants.dart';
import 'package:pov/utils/vr_video_player.dart';
import 'package:pov/widgets/buttons/SquaredIconTextButton.dart';
import 'package:just_audio/just_audio.dart';
import 'package:video_player_extra/video_player.dart';

class InteractiveVisionStoryPage extends StatefulWidget {
  final List<StoryNode> storyNodes;
  final String aspectRatio;
  final String stereoMapping;
  final String videoStyle;

  const InteractiveVisionStoryPage({
    super.key, 
    required this.storyNodes,
    required this.aspectRatio,
    required this.stereoMapping,
    required this.videoStyle,
  });

  @override
  _InteractiveVisionStoryPageState createState() =>
      _InteractiveVisionStoryPageState();
}

class _InteractiveVisionStoryPageState
    extends State<InteractiveVisionStoryPage> {
  VideoPlayerController? _currentController;
  VideoPlayerController? _nextController;
  final AudioPlayer _audioPlayer = AudioPlayer();
  late ConcatenatingAudioSource _playlist;
  int _currentNodeIndex = 0;
  bool _showChoices = false;
  int _selectedOptionIndex = 0;
  double _timerProgress = 0.0;
  bool _isVideoPlaying = true;
  bool _isTransitioning = false;
  bool _isDisposed = false;
  bool _isEnded = false;

  @override
  void initState() {
    super.initState();
    _initializeAudioPlaylist();
    _initializeVideo();
  }

  void _initializeAudioPlaylist() {
    _playlist = ConcatenatingAudioSource(
      useLazyPreparation: false,
      shuffleOrder: DefaultShuffleOrder(),
      children: widget.storyNodes
          .map((node) {
            if (node.videoUrl.isEmpty) {
              print("Empty video URL");
              return null;
            }
            return node.isLocalVideo
                ? AudioSource.file(node.videoUrl)
                : AudioSource.uri(Uri.parse(node.videoUrl));
          })
          .where((source) => source != null)
          .cast<AudioSource>()
          .toList(),
    );

    _audioPlayer.setAudioSource(_playlist,
        initialIndex: 0, initialPosition: Duration.zero, preload: true);
  }

  Future<void> _initializeVideo() async {
    if (_isDisposed) return;

    try {
      _currentController = await _initializeController(
        widget.storyNodes[_currentNodeIndex].videoUrl,
        widget.storyNodes[_currentNodeIndex].isLocalVideo,
      );
      _currentController?.play();
      _currentController?.addListener(_videoListener);
      _currentController?.setVolume(0);

      _audioPlayer.play();

      if (_currentNodeIndex + 1 < widget.storyNodes.length) {
        _nextController = await _initializeController(
          widget.storyNodes[_currentNodeIndex + 1].videoUrl,
          widget.storyNodes[_currentNodeIndex + 1].isLocalVideo,
        );
        _nextController?.setVolume(0);
      }

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      print("Error initializing video: $e");
    }
  }

  Future<VideoPlayerController> _initializeController(
      String url, bool isLocal) async {
    if (url.isEmpty) {
      setState(() {
        _isEnded = true;
      });
      return VideoPlayerController.network('');
    } else {
      _isEnded = false;
    }

    final controller = isLocal
        ? VideoPlayerController.file(File(url),
            videoPlayerOptions: VideoPlayerOptions(
                mixWithOthers: true,
                mediaFormat: _getMediaFormat(widget.aspectRatio, widget.stereoMapping)))
        : VideoPlayerController.network(url,
            videoPlayerOptions: VideoPlayerOptions(
                mixWithOthers: true,
                mediaFormat: _getMediaFormat(widget.aspectRatio, widget.stereoMapping)));

    try {
      await controller.initialize();
    } catch (e) {
      print("Error initializing video: $e");
      throw Exception("Failed to initialize video: $e");
    }

    if (!controller.value.isInitialized) {
      throw Exception("Video controller not initialized");
    }

    controller.setVolume(0);

    return controller;
  }

  int _getMediaFormat(String aspectRatio, String stereoMapping) {
    if (aspectRatio == 'VR180') {
      if (stereoMapping == 'Side By Side') {
        return MediaFormat.VR3D180_SBS;
      } else if (stereoMapping == 'Top Bottom') {
        return MediaFormat.VR3D180_OU;
      }
      return MediaFormat.VR2D180;
    } else if (aspectRatio == 'VR360') {
      if (stereoMapping == 'Side By Side') {
        return MediaFormat.VR3D360_SBS;
      } else if (stereoMapping == 'Top Bottom') {
        return MediaFormat.VR3D360_OU;
      }

      return MediaFormat.VR2D360;
    }

    // Default to 2D 16:9 for other cases
    return MediaFormat.STANDARD;
  }

  void _videoListener() {
    if (_isDisposed || _currentController == null) return;

    if (_currentController!.value.position >=
        _currentController!.value.duration - const Duration(seconds: 15)) {
      if (!_showChoices &&
          widget.storyNodes[_currentNodeIndex].options.length > 1) {
        setState(() {
          _showChoices = true;
        });
        _startTimer();
      }
    }

    if (_currentController!.value.position >=
        _currentController!.value.duration) {
      _transitionToNextScene();
      _currentTimer?.cancel();
    }
  }

  Timer? _currentTimer;
  void _startTimer() {
    const timerDuration = Duration(seconds: 15);
    const timerInterval = Duration(milliseconds: 50);
    var elapsed = Duration.zero;

    Timer.periodic(timerInterval, (timer) {
      if (_isDisposed) {
        timer.cancel();
        return;
      }

      if (mounted) {
        setState(() {
          _currentTimer = timer;
          elapsed += timerInterval;
          _timerProgress =
              elapsed.inMilliseconds / timerDuration.inMilliseconds;
        });

        if (elapsed >= timerDuration) {
          timer.cancel();
          _transitionToNextScene();
        }
      } else {
        timer.cancel();
      }
    });
  }

  bool _isDialogVisible = false;

  Future<void> _transitionToNextScene() async {
    try {
      if (_isEnded || widget.storyNodes.length <= _currentNodeIndex + 1) {
        if (!_isDialogVisible) {
          await _showEndDialog();
          setState(() {
            _isEnded = true;
            _isDialogVisible = true;
          });
        }
        return;
      }

      if (_isTransitioning || _isDisposed) return;

      setState(() {
        _isTransitioning = true;
        _showChoices = false;
      });

      _currentController?.removeListener(_videoListener);

      int nextNodeIndex;

      if (widget.storyNodes[_currentNodeIndex].options.isNotEmpty) {
        _selectedOptionIndex = _selectedOptionIndex.clamp(
            0, widget.storyNodes[_currentNodeIndex].options.length - 1);
        String nextVideoUrl = widget.storyNodes[_currentNodeIndex]
            .options[_selectedOptionIndex].videoUrl;
        nextNodeIndex = widget.storyNodes
            .indexWhere((node) => node.videoUrl == nextVideoUrl);
      } else {
        nextNodeIndex = _currentNodeIndex + 1;
      }

      if (nextNodeIndex != -1 && nextNodeIndex < widget.storyNodes.length) {
        _currentNodeIndex = nextNodeIndex;

        _currentController?.pause();
        _currentController = _nextController;

        _currentController?.setVolume(0);
        _currentController?.play();
        _currentController?.addListener(_videoListener);

        if (_currentNodeIndex + 1 < widget.storyNodes.length) {
          _nextController = await _initializeController(
            widget.storyNodes[_currentNodeIndex + 1].videoUrl,
            widget.storyNodes[_currentNodeIndex + 1].isLocalVideo,
          );
        } else {
          _nextController = null;
        }
      } else {
        print('No next node found');
        _isEnded = true;
      }

      setState(() {
        _isTransitioning = false;
      });
    } catch (e) {
      print('Error during transition: $e');
      setState(() {
        _isTransitioning = false;
      });
    }
  }

  Future<void> _showEndDialog() async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'Interactive Vision Ended',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          content: Text(
            'You have reached the end of the interactive vision.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text(
                'OK',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  void _togglePlayPause() {
    if (_isDisposed || _currentController == null) return;

    setState(() {
      _isVideoPlaying = !_isVideoPlaying;
      if (_isVideoPlaying) {
        _currentController?.play();
        _audioPlayer.play();
      } else {
        _currentController?.pause();
        _audioPlayer.pause();
      }
    });
  }

  void _rewind() {
    if (_currentController != null) {
      final newPosition =
          _currentController!.value.position - const Duration(seconds: 10);
      _currentController!
          .seekTo(newPosition < Duration.zero ? Duration.zero : newPosition);
      _audioPlayer
          .seek(newPosition < Duration.zero ? Duration.zero : newPosition);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      extendBodyBehindAppBar: true,
      extendBody: true,
      body: SafeArea(
        top: false,
        bottom: false,
        child: Stack(
          children: [
            Stack(
              children: [
                if (_nextController != null) _buildVideoPlayer(_nextController),
                _buildVideoPlayer(_currentController),
              ],
            ),
            if (_showChoices)
              Positioned(
                left: 0,
                right: 0,
                bottom: 36,
                child: ChoiceCard(
                  poll: Poll(
                    pk: 0,
                    question: widget.storyNodes[_currentNodeIndex].question,
                    items: widget.storyNodes[_currentNodeIndex].options
                        .map((option) => PollItem(
                            text: option.text, percentage: 0, votes: 0, selected: false))
                        .toList(),
                    totalVotes: 0,
                  ),
                  onVote: (index) {
                    setState(() {
                      _selectedOptionIndex = index;
                    });
                  },
                  timerProgress: _timerProgress,
                  selectedIndex: _selectedOptionIndex,
                ),
              ),
            Positioned(
              top: 40,
              left: 16,
              child: IconButton(
                icon: Icon(
                  Icons.arrow_back,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Positioned(
              top: 40,
              right: 16,
              child: SquareIconTextButton(
                icon: Icon(
                  Icons.replay_10,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                text: 'Rewind',
                onPressed: _rewind,
                size: 50,
                color: Theme.of(context).colorScheme.primaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoPlayer(VideoPlayerController? controller) {
    if (controller == null || !controller.value.isInitialized) {
      return Container();
    }

    return GestureDetector(
      onTap: _togglePlayPause,
      child: SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.fitHeight,
          child: SizedBox(
            width: controller.value.size.width,
            height: controller.value.size.height,
            child: VRVideoPlayer(
              controller: controller,
              mediaFormat: _getMediaFormat(widget.aspectRatio, widget.stereoMapping),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _isDisposed = true;
    _audioPlayer.dispose();
    super.dispose();
  }
}

class StoryNode {
  final String videoUrl;
  final List<StoryOption> options;
  final bool isLocalVideo;
  final String question;

  StoryNode({
    required this.videoUrl,
    this.options = const [],
    this.isLocalVideo = true,
    this.question = '',
  });
}

class StoryOption {
  final String text;
  final String videoUrl;
  final bool isLocalVideo;

  StoryOption({
    required this.text,
    required this.videoUrl,
    this.isLocalVideo = true,
  });
}

class ChoiceCard extends StatelessWidget {
  final Poll poll;
  final Function(int) onVote;
  final double timerProgress;
  final int selectedIndex;

  const ChoiceCard({
    super.key,
    required this.poll,
    required this.onVote,
    required this.timerProgress,
    required this.selectedIndex,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LinearProgressIndicator(
            value: 1 - timerProgress,
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(
              Theme.of(context).colorScheme.primary,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  poll.question,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontFamily: 'GilroySemiBold',
                  ),
                ),
                const SizedBox(height: 16),
                ...poll.items.asMap().entries.map((entry) {
                  int index = entry.key;
                  PollItem item = entry.value;
                  return GestureDetector(
                    onTap: () => onVote(index),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: index == selectedIndex ? 1 : 0,
                              backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Theme.of(context).colorScheme.primary,
                              ),
                              minHeight: 48,
                            ),
                          ),
                          Positioned.fill(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.text,
                                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                        fontFamily: 'GilroyMedium',
                                        color: Theme.of(context).colorScheme.onSurface,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (index == selectedIndex)
                                    Icon(
                                      Icons.check_circle,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


// import 'dart:async';
// import 'package:flutter/material.dart';
// import 'dart:io';
// import 'package:pov/models/poll.dart';
// import 'package:pov/themes/constants.dart';
// import 'package:pov/utils/vr_video_player.dart';
// import 'package:pov/widgets/buttons/SquaredIconTextButton.dart';
// import 'package:just_audio/just_audio.dart';
// import 'package:video_player_extra/video_player.dart';

// class InteractiveVisionStoryPage extends StatefulWidget {
//   final List<StoryNode> storyNodes;
//   final String aspectRatio;
//   final String stereoMapping;
//   final String videoStyle;

//   const InteractiveVisionStoryPage({
//     super.key, 
//     required this.storyNodes,
//     required this.aspectRatio,
//     required this.stereoMapping,
//     required this.videoStyle,
//   });

//   @override
//   _InteractiveVisionStoryPageState createState() =>
//       _InteractiveVisionStoryPageState();
// }

// class _InteractiveVisionStoryPageState
//     extends State<InteractiveVisionStoryPage> {
//   VideoPlayerController? _currentController;
//   VideoPlayerController? _nextController;
//   AudioPlayer _audioPlayer = AudioPlayer();
//   late ConcatenatingAudioSource _playlist;
//   int _currentNodeIndex = 0;
//   bool _showChoices = false;
//   int _selectedOptionIndex = 0;
//   double _timerProgress = 0.0;
//   bool _isVideoPlaying = true;
//   bool _isTransitioning = false;
//   bool _isDisposed = false;
//   bool _isEnded = false;

//   @override
//   void initState() {
//     super.initState();
//     _initializeAudioPlaylist();
//     _initializeVideo();
//   }

//   void _initializeAudioPlaylist() {
//     _playlist = ConcatenatingAudioSource(
//       useLazyPreparation: false,
//       shuffleOrder: DefaultShuffleOrder(),
//       children: widget.storyNodes
//           .map((node) {
//             if (node.videoUrl.isEmpty) {
//               print("Empty video URL");
//               return null;
//             }
//             return node.isLocalVideo
//                 ? AudioSource.file(node.videoUrl)
//                 : AudioSource.uri(Uri.parse(node.videoUrl));
//           })
//           .where((source) => source != null)
//           .cast<AudioSource>()
//           .toList(),
//     );

//     _audioPlayer.setAudioSource(_playlist,
//         initialIndex: 0, initialPosition: Duration.zero, preload: true);
//   }

//   Future<void> _initializeVideo() async {
//     if (_isDisposed) return;

//     try {
//       _currentController = await _initializeController(
//         widget.storyNodes[_currentNodeIndex].videoUrl,
//         widget.storyNodes[_currentNodeIndex].isLocalVideo,
//       );
//       _currentController?.play();
//       _currentController?.addListener(_videoListener);
//       _currentController?.setVolume(0);

//       _audioPlayer.play();

//       if (_currentNodeIndex + 1 < widget.storyNodes.length) {
//         _nextController = await _initializeController(
//           widget.storyNodes[_currentNodeIndex + 1].videoUrl,
//           widget.storyNodes[_currentNodeIndex + 1].isLocalVideo,
//         );
//         _nextController?.setVolume(0);
//       }

//       if (mounted) {
//         setState(() {});
//       }
//     } catch (e) {
//       print("Error initializing video: $e");
//     }
//   }

//   Future<VideoPlayerController> _initializeController(
//       String url, bool isLocal) async {
//     if (url.isEmpty) {
//       setState(() {
//         _isEnded = true;
//       });
//       return VideoPlayerController.network('');
//     } else {
//       _isEnded = false;
//     }

//     final controller = isLocal
//         ? VideoPlayerController.file(File(url),
//             videoPlayerOptions: VideoPlayerOptions(
//                 mixWithOthers: true,
//                 mediaFormat: _getMediaFormat(widget.aspectRatio, widget.stereoMapping)))
//         : VideoPlayerController.network(url,
//             videoPlayerOptions: VideoPlayerOptions(
//                 mixWithOthers: true,
//                 mediaFormat: _getMediaFormat(widget.aspectRatio, widget.stereoMapping)));

//     try {
//       await controller.initialize();
//     } catch (e) {
//       print("Error initializing video: $e");
//       throw Exception("Failed to initialize video: $e");
//     }

//     if (!controller.value.isInitialized) {
//       throw Exception("Video controller not initialized");
//     }

//     controller.setVolume(0);

//     return controller;
//   }

//   int _getMediaFormat(String aspectRatio, String stereoMapping) {
//     if (aspectRatio == 'VR180') {
//       if (stereoMapping == 'Side By Side') {
//         return MediaFormat.VR3D180_SBS;
//       } else if (stereoMapping == 'Top Bottom') {
//         return MediaFormat.VR3D180_OU;
//       }
//       return MediaFormat.VR2D180;
//     } else if (aspectRatio == 'VR360') {
//       if (stereoMapping == 'Side By Side') {
//         return MediaFormat.VR3D360_SBS;
//       } else if (stereoMapping == 'Top Bottom') {
//         return MediaFormat.VR3D360_OU;
//       }

//       return MediaFormat.VR2D360;
//     }

//     // Default to 2D 16:9 for other cases
//     return MediaFormat.STANDARD;
//   }

//   void _videoListener() {
//     if (_isDisposed || _currentController == null) return;

//     if (_currentController!.value.position >=
//         _currentController!.value.duration - const Duration(seconds: 15)) {
//       if (!_showChoices &&
//           widget.storyNodes[_currentNodeIndex].options.length > 1) {
//         setState(() {
//           _showChoices = true;
//         });
//         _startTimer();
//       }
//     }

//     if (_currentController!.value.position >=
//         _currentController!.value.duration) {
//       _transitionToNextScene();
//       _currentTimer?.cancel();
//     }
//   }

//   Timer? _currentTimer;
//   void _startTimer() {
//     const timerDuration = Duration(seconds: 15);
//     const timerInterval = Duration(milliseconds: 50);
//     var elapsed = Duration.zero;

//     Timer.periodic(timerInterval, (timer) {
//       if (_isDisposed) {
//         timer.cancel();
//         return;
//       }

//       if (mounted) {
//         setState(() {
//           _currentTimer = timer;
//           elapsed += timerInterval;
//           _timerProgress =
//               elapsed.inMilliseconds / timerDuration.inMilliseconds;
//         });

//         if (elapsed >= timerDuration) {
//           timer.cancel();
//           _transitionToNextScene();
//         }
//       } else {
//         timer.cancel();
//       }
//     });
//   }

//   bool _isDialogVisible = false;

//   Future<void> _transitionToNextScene() async {
//     try {
//       if (_isEnded || widget.storyNodes.length <= _currentNodeIndex + 1) {
//         if (!_isDialogVisible) {
//           await _showEndDialog();
//           setState(() {
//             _isEnded = true;
//             _isDialogVisible = true;
//           });
//         }
//         return;
//       }

//       if (_isTransitioning || _isDisposed) return;

//       setState(() {
//         _isTransitioning = true;
//         _showChoices = false;
//       });

//       _currentController?.removeListener(_videoListener);

//       int nextNodeIndex;

//       if (widget.storyNodes[_currentNodeIndex].options.isNotEmpty) {
//         _selectedOptionIndex = _selectedOptionIndex.clamp(
//             0, widget.storyNodes[_currentNodeIndex].options.length - 1);
//         String nextVideoUrl = widget.storyNodes[_currentNodeIndex]
//             .options[_selectedOptionIndex].videoUrl;
//         nextNodeIndex = widget.storyNodes
//             .indexWhere((node) => node.videoUrl == nextVideoUrl);
//       } else {
//         nextNodeIndex = _currentNodeIndex + 1;
//       }

//       if (nextNodeIndex != -1 && nextNodeIndex < widget.storyNodes.length) {
//         _currentNodeIndex = nextNodeIndex;

//         _currentController?.dispose();
//         _currentController = _nextController;

//         _currentController?.setVolume(0);
//         _currentController?.play();
//         _currentController?.addListener(_videoListener);

//         if (_currentNodeIndex + 1 < widget.storyNodes.length) {
//           _nextController = await _initializeController(
//             widget.storyNodes[_currentNodeIndex + 1].videoUrl,
//             widget.storyNodes[_currentNodeIndex + 1].isLocalVideo,
//           );
//         } else {
//           _nextController = null;
//         }
//       } else {
//         print('No next node found');
//         _isEnded = true;
//       }

//       setState(() {
//         _isTransitioning = false;
//       });
//     } catch (e) {
//       print('Error during transition: $e');
//       setState(() {
//         _isTransitioning = false;
//       });
//     }
//   }

//   Future<void> _showEndDialog() async {
//     await showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (BuildContext context) {
//         return AlertDialog(
//           title: Text('Interactive Vision Ended'),
//           content: Text('You have reached the end of the interactive vision.'),
//           actions: <Widget>[
//             TextButton(
//               child: Text('OK'),
//               onPressed: () {
//                 Navigator.of(context).pop();
//                 Navigator.of(context).pop();
//               },
//             ),
//           ],
//         );
//       },
//     );
//   }

//   void _togglePlayPause() {
//     if (_isDisposed || _currentController == null) return;

//     setState(() {
//       _isVideoPlaying = !_isVideoPlaying;
//       if (_isVideoPlaying) {
//         _currentController?.play();
//         _audioPlayer.play();
//       } else {
//         _currentController?.pause();
//         _audioPlayer.pause();
//       }
//     });
//   }

//   void _rewind() {
//     if (_currentController != null) {
//       final newPosition =
//           _currentController!.value.position - Duration(seconds: 10);
//       _currentController!
//           .seekTo(newPosition < Duration.zero ? Duration.zero : newPosition);
//       _audioPlayer
//           .seek(newPosition < Duration.zero ? Duration.zero : newPosition);
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.black,
//       extendBodyBehindAppBar: true,
//       extendBody: true,
//       body: SafeArea(
//         top: false,
//         bottom: false,
//         child: Stack(
//           children: [
//             Stack(
//               children: [
//                 if (_nextController != null) _buildVideoPlayer(_nextController),
//                 _buildVideoPlayer(_currentController),
//               ],
//             ),
//             if (_showChoices)
//               Positioned(
//                 left: 0,
//                 right: 0,
//                 bottom: 36,
//                 child: ChoiceCard(
//                   poll: Poll(
//                     pk: 0,
//                     question: widget.storyNodes[_currentNodeIndex].question,
//                     items: widget.storyNodes[_currentNodeIndex].options
//                         .map((option) => PollItem(
//                             text: option.text, percentage: 0, votes: 0))
//                         .toList(),
//                     totalVotes: 0,
//                   ),
//                   onVote: (index) {
//                     setState(() {
//                       _selectedOptionIndex = index;
//                     });
//                   },
//                   timerProgress: _timerProgress,
//                   selectedIndex: _selectedOptionIndex,
//                 ),
//               ),
//             Positioned(
//               top: 40,
//               left: 16,
//               child: IconButton(
//                 icon: const Icon(Icons.arrow_back, color: Colors.white),
//                 onPressed: () => Navigator.of(context).pop(),
//               ),
//             ),
//             Positioned(
//               top: 40,
//               right: 16,
//               child: SquareIconTextButton(
//                 icon: Icon(Icons.replay_10, color: Colors.white),
//                 text: 'Rewind',
//                 onPressed: _rewind,
//                 size: 50,
//                 color: primaryColorLight,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildVideoPlayer(VideoPlayerController? controller) {
//     if (controller == null || !controller.value.isInitialized) {
//       return Container();
//     }

//     return GestureDetector(
//       onTap: _togglePlayPause,
//       child: SizedBox.expand(
//         child: FittedBox(
//           fit: BoxFit.cover,
//           child: SizedBox(
//             width: controller.value.size.width,
//             height: controller.value.size.height,
//             child: VRVideoPlayer(
//               controller: controller,
//               mediaFormat: _getMediaFormat(widget.aspectRatio, widget.stereoMapping),
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   @override
//   void dispose() {
//     _isDisposed = true;
//     _currentController?.dispose();
//     _nextController?.dispose();
//     _audioPlayer.dispose();
//     super.dispose();
//   }
// }

// // import 'dart:async';
// // import 'package:flutter/material.dart';
// // import 'dart:io';
// // import 'package:pov/models/poll.dart';
// // import 'package:video_player/video_player.dart';
// // import 'package:pov/themes/constants.dart';
// // import 'package:pov/widgets/buttons/SquaredIconTextButton.dart';
// // import 'package:just_audio/just_audio.dart';

// // class MyInteractiveVisionStoryPage extends StatefulWidget {
// //   final List<StoryNode> storyNodes;

// //   const MyInteractiveVisionStoryPage({Key? key, required this.storyNodes})
// //       : super(key: key);

// //   @override
// //   _MyInteractiveVisionStoryPageState createState() =>
// //       _MyInteractiveVisionStoryPageState();
// // }

// // class _MyInteractiveVisionStoryPageState
// //     extends State<MyInteractiveVisionStoryPage> {
// //   VideoPlayerController? _currentController;
// //   VideoPlayerController? _nextController;
// //   AudioPlayer _audioPlayer = AudioPlayer();
// //   late ConcatenatingAudioSource _playlist;
// //   int _currentNodeIndex = 0;
// //   bool _showChoices = false;
// //   int _selectedOptionIndex = 0;
// //   double _timerProgress = 0.0;
// //   bool _isVideoPlaying = true;
// //   bool _isTransitioning = false;
// //   bool _isDisposed = false;
// //   bool _isEnded = false;

// //   @override
// //   void initState() {
// //     super.initState();
// //     _initializeAudioPlaylist();
// //     _initializeVideo();
// //   }

// //   void _initializeAudioPlaylist() {
// //     _playlist = ConcatenatingAudioSource(
// //       useLazyPreparation: false,
// //       shuffleOrder: DefaultShuffleOrder(),
// //       children: widget.storyNodes
// //           .map((node) {
// //             if (node.videoUrl.isEmpty) {
// //               print("Empty video URL");
// //               return null;
// //             }
// //             return node.isLocalVideo
// //                 ? AudioSource.file(node.videoUrl)
// //                 : AudioSource.uri(Uri.parse(node.videoUrl));
// //           })
// //           .where((source) => source != null)
// //           .cast<AudioSource>()
// //           .toList(),
// //     );

// //     _audioPlayer.setAudioSource(_playlist,
// //         initialIndex: 0, initialPosition: Duration.zero, preload: true);
// //   }

// //   Future<void> _initializeVideo() async {
// //     if (_isDisposed) return;

// //     try {
// //       _currentController = await _initializeController(
// //         widget.storyNodes[_currentNodeIndex].videoUrl,
// //         widget.storyNodes[_currentNodeIndex].isLocalVideo,
// //       );
// //       _currentController?.play();
// //       _currentController?.addListener(_videoListener);

// //       _currentController?.setVolume(0);

// //       _audioPlayer.play();

// //       if (_currentNodeIndex + 1 < widget.storyNodes.length) {
// //         _nextController = await _initializeController(
// //           widget.storyNodes[_currentNodeIndex + 1].videoUrl,
// //           widget.storyNodes[_currentNodeIndex + 1].isLocalVideo,
// //         );

// //         _nextController?.setVolume(0);
// //       }

// //       if (mounted) {
// //         setState(() {});
// //       }
// //     } catch (e) {
// //       print("Error initializing video: $e");
// //     }
// //   }

// //   Future<VideoPlayerController> _initializeController(
// //       String url, bool isLocal) async {
// //     if (url.isEmpty) {
// //       setState(() {
// //         _isEnded = true;
// //       });
// //       return VideoPlayerController.network('');
// //     } else {
// //       _isEnded = false;
// //     }

// //     final controller = isLocal
// //         ? VideoPlayerController.file(File(url),
// //             videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true, allowBackgroundPlayback: true))
// //         : VideoPlayerController.network(url);

// //     try {
// //       await controller.initialize();
// //     } catch (e) {
// //       print("Error initializing video: $e");
// //       throw Exception("Failed to initialize video: $e");
// //     }

// //     if (!controller.value.isInitialized) {
// //       throw Exception("Video controller not initialized");
// //     }

// //     controller.setVolume(0);

// //     return controller;
// //   }

// //   void _videoListener() {
// //     if (_isDisposed || _currentController == null) return;

// //     if (_currentController!.value.position >=
// //         _currentController!.value.duration - const Duration(seconds: 15)) {
// //       if (!_showChoices &&
// //           widget.storyNodes[_currentNodeIndex].options.length > 1) {
// //         setState(() {
// //           _showChoices = true;
// //         });
// //         _startTimer();
// //       }
// //     }

// //     if (_currentController!.value.position >=
// //         _currentController!.value.duration) {
// //       _transitionToNextScene();
// //       _currentTimer?.cancel();
// //     }
// //   }

// //   Timer? _currentTimer;
// //   void _startTimer() {
// //     const timerDuration = Duration(seconds: 15);
// //     const timerInterval = Duration(milliseconds: 50);
// //     var elapsed = Duration.zero;

// //     Timer.periodic(timerInterval, (timer) {
// //       if (_isDisposed) {
// //         timer.cancel();
// //         return;
// //       }

// //       if (mounted) {
// //         setState(() {
// //           _currentTimer = timer;
// //           elapsed += timerInterval;
// //           _timerProgress =
// //               elapsed.inMilliseconds / timerDuration.inMilliseconds;
// //         });
// //       } else {
// //         timer.cancel();
// //       }
// //     });
// //   }

// //   bool _isDialogVisible = false;

// //   Future<void> _transitionToNextScene() async {
// //     try {
// //       if (_isEnded || widget.storyNodes.length <= _currentNodeIndex + 1) {
// //         if (!_isDialogVisible) {
// //           await _showEndDialog();
// //           setState(() {
// //             _isEnded = true;
// //             _isDialogVisible = true;
// //           });
// //         }
// //         return;
// //       }

// //       if (_isTransitioning || _isDisposed) return;

// //       setState(() {
// //         _isTransitioning = true;
// //         _showChoices = false;
// //       });

// //       _currentController?.removeListener(_videoListener);

// //       int nextNodeIndex;

// //       if (widget.storyNodes[_currentNodeIndex].options.isNotEmpty) {
// //         _selectedOptionIndex = _selectedOptionIndex.clamp(
// //             0, widget.storyNodes[_currentNodeIndex].options.length - 1);
// //         nextNodeIndex = widget.storyNodes.indexWhere((node) =>
// //             node.videoUrl ==
// //             widget.storyNodes[_currentNodeIndex].options[_selectedOptionIndex]
// //                 .videoUrl);
// //       } else {
// //         nextNodeIndex = _currentNodeIndex + 1;
// //       }

// //       if (nextNodeIndex != -1 && nextNodeIndex < widget.storyNodes.length) {
// //         _currentNodeIndex = nextNodeIndex;

// //         // Dispose of the current controller
// //         await _currentController?.dispose();

// //         // Switch to the next controller
// //         _currentController = _nextController;
// //         _currentController?.play();
// //         _currentController?.addListener(_videoListener);

// //         // Prepare the next controller
// //         if (_currentNodeIndex + 1 < widget.storyNodes.length) {
// //           _nextController = await _initializeController(
// //             widget.storyNodes[_currentNodeIndex + 1].videoUrl,
// //             widget.storyNodes[_currentNodeIndex + 1].isLocalVideo,
// //           );
// //         } else {
// //           _nextController = null;
// //         }
// //       } else {
// //         print('No next node found');
// //         _isEnded = true;
// //       }

// //       setState(() {
// //         _isTransitioning = false;
// //       });
// //     } catch (e) {
// //       print('Error during transition: $e');
// //       setState(() {
// //         _isTransitioning = false;
// //       });
// //     }
// //   }

// //   Future<void> _showEndDialog() async {
// //     await showDialog(
// //       context: context,
// //       barrierDismissible: false,
// //       builder: (BuildContext context) {
// //         return AlertDialog(
// //           title: Text('Interactive Vision Ended'),
// //           content: Text('You have reached the end of the interactive vision.'),
// //           actions: <Widget>[
// //             TextButton(
// //               child: Text('OK'),
// //               onPressed: () {
// //                 Navigator.of(context).pop();
// //                 Navigator.of(context).pop();
// //               },
// //             ),
// //           ],
// //         );
// //       },
// //     );
// //   }

// //   void _togglePlayPause() {
// //     if (_isDisposed || _currentController == null) return;

// //     setState(() {
// //       _isVideoPlaying = !_isVideoPlaying;
// //       if (_isVideoPlaying) {
// //         _currentController?.play();
// //         _audioPlayer.play();
// //       } else {
// //         _currentController?.pause();
// //         _audioPlayer.pause();
// //       }
// //     });
// //   }

// //   void _rewind() {
// //     if (_currentController != null) {
// //       final newPosition =
// //           _currentController!.value.position - Duration(seconds: 10);
// //       _currentController!
// //           .seekTo(newPosition < Duration.zero ? Duration.zero : newPosition);
// //       _audioPlayer
// //           .seek(newPosition < Duration.zero ? Duration.zero : newPosition);
// //     }
// //   }

// //   @override
// //   Widget build(BuildContext context) {
// //     return Scaffold(
// //       backgroundColor: Colors.black,
// //       extendBodyBehindAppBar: true,
// //       extendBody: true,
// //       body: SafeArea(
// //         top: false,
// //         bottom: false,
// //         child: Stack(
// //           children: [
// //             _buildVideoPlayer(_currentController),
// //             if (_showChoices)
// //               Positioned(
// //                 left: 0,
// //                 right: 0,
// //                 bottom: 36,
// //                 child: ChoiceCard(
// //                   poll: Poll(
// //                     pk: 0,
// //                     question: widget.storyNodes[_currentNodeIndex].question,
// //                     items: widget.storyNodes[_currentNodeIndex].options
// //                         .map((option) => PollItem(
// //                             text: option.text, percentage: 0, votes: 0))
// //                         .toList(),
// //                     totalVotes: 0,
// //                   ),
// //                   onVote: (index) {
// //                     setState(() {
// //                       _selectedOptionIndex = index;
// //                     });
// //                   },
// //                   timerProgress: _timerProgress,
// //                   selectedIndex: _selectedOptionIndex,
// //                 ),
// //               ),
// //             Positioned(
// //               top: 40,
// //               left: 16,
// //               child: IconButton(
// //                 icon: const Icon(Icons.arrow_back, color: Colors.white),
// //                 onPressed: () => Navigator.of(context).pop(),
// //               ),
// //             ),
// //             Positioned(
// //               top: 40,
// //               right: 16,
// //               child: SquareIconTextButton(
// //                 icon: Icon(Icons.replay_10, color: Colors.white),
// //                 text: 'Rewind',
// //                 onPressed: _rewind,
// //                 size: 50,
// //                 color: primaryColorLight,
// //               ),
// //             ),
// //           ],
// //         ),
// //       ),
// //     );
// //   }

// //   Widget _buildVideoPlayer(VideoPlayerController? controller) {
// //     if (controller == null || !controller.value.isInitialized) {
// //       return Container();
// //     }

// //     // return GestureDetector(
// //     //   onTap: _togglePlayPause,
// //     //   child: Container(
// //     //     width: double.infinity,
// //     //     height: double.infinity,
// //     //     child: FittedBox(
// //     //       fit: BoxFit.cover,
// //     //       child: SizedBox(
// //     //         width: controller.value.size.width,
// //     //         height: controller.value.size.height,
// //     //         child: VideoPlayer(controller),
// //     //       ),
// //     //     ),
// //     //   ),
// //     // );

// //     return GestureDetector(
// //       onTap: _togglePlayPause,
// //       child: Center(
// //         child: AspectRatio(
// //           aspectRatio: controller.value.aspectRatio,
// //           child: VideoPlayer(controller),
// //         ),
// //       ),
// //     );
// //   }

// //   @override
// //   void dispose() {
// //     _isDisposed = true;
// //     _currentController?.dispose();
// //     _nextController?.dispose();
// //     _audioPlayer.dispose();
// //     super.dispose();
// //   }
// // }

// // import 'dart:async';

// // import 'package:flutter/material.dart';
// // import 'package:better_player/better_player.dart';
// // import 'package:just_audio/just_audio.dart';
// // import 'package:pov/models/poll.dart';
// // import 'package:pov/themes/constants.dart';
// // import 'package:pov/widgets/buttons/SquaredIconTextButton.dart';

// // class InteractiveVisionStoryPage extends StatefulWidget {
// //   final List<StoryNode> storyNodes;

// //   const InteractiveVisionStoryPage({Key? key, required this.storyNodes})
// //       : super(key: key);

// //   @override
// //   _InteractiveVisionStoryPageState createState() =>
// //       _InteractiveVisionStoryPageState();
// // }

// // class _InteractiveVisionStoryPageState
// //     extends State<InteractiveVisionStoryPage> {
// //   BetterPlayerController? _currentController;
// //   BetterPlayerController? _nextController;
// //   AudioPlayer _audioPlayer = AudioPlayer();
// //   late ConcatenatingAudioSource _playlist;
// //   int _currentNodeIndex = 0;
// //   bool _showChoices = false;
// //   int _selectedOptionIndex = 0;
// //   double _timerProgress = 0.0;
// //   bool _isVideoPlaying = true;
// //   bool _isTransitioning = false;
// //   bool _isDisposed = false;
// //   bool _isEnded = false;
// //   bool _isDialogVisible = false;

// //   @override
// //   void initState() {
// //     super.initState();
// //     _initializeAudioPlaylist();
// //     _initializeVideo();
// //   }

// //   void _initializeAudioPlaylist() {
// //     _playlist = ConcatenatingAudioSource(
// //       useLazyPreparation: false,
// //       shuffleOrder: DefaultShuffleOrder(),
// //       children: widget.storyNodes
// //           .map((node) => node.isLocalVideo
// //               ? AudioSource.file(node.videoUrl)
// //               : AudioSource.uri(Uri.parse(node.videoUrl)))
// //           .toList(),
// //     );
// //     _audioPlayer.setAudioSource(_playlist,
// //         initialIndex: 0, initialPosition: Duration.zero);
// //   }

// //   Future<void> _initializeVideo() async {
// //     if (_isDisposed) return;

// //     try {
// //       _currentController = await _initializeController(
// //         widget.storyNodes[_currentNodeIndex].videoUrl,
// //         widget.storyNodes[_currentNodeIndex].isLocalVideo,
// //       );
// //       _currentController?.play();
// //       _currentController?.addEventsListener(_onPlayerEvent);

// //       _audioPlayer.play();

// //       if (_currentNodeIndex + 1 < widget.storyNodes.length) {
// //         _nextController = await _initializeController(
// //           widget.storyNodes[_currentNodeIndex + 1].videoUrl,
// //           widget.storyNodes[_currentNodeIndex + 1].isLocalVideo,
// //         );
// //       }

// //       if (mounted) {
// //         setState(() {});
// //       }
// //     } catch (e) {
// //       print("Error initializing video: $e");
// //     }
// //   }

// //     Future<BetterPlayerController> _initializeController(String url, bool isLocal) async {
// //     final dataSource = BetterPlayerDataSource(
// //       isLocal ? BetterPlayerDataSourceType.file : BetterPlayerDataSourceType.network,
// //       url,
// //     );

// //     final controller = BetterPlayerController(
// //       const BetterPlayerConfiguration(
// //         autoPlay: false,
// //         looping: false,
// //         aspectRatio: 16 / 9,
// //         fit: BoxFit.contain,
// //         controlsConfiguration: BetterPlayerControlsConfiguration(
// //           showControls: false,
// //         ),
// //       ),
// //     );

// //     await controller.setupDataSource(dataSource);
// //     controller.setVolume(0.0);  // Mute the video player
// //     return controller;
// //   }

// //   void _onPlayerEvent(BetterPlayerEvent event) {
// //     if (event.betterPlayerEventType == BetterPlayerEventType.finished) {
// //       _transitionToNextScene();
// //     } else if (event.betterPlayerEventType == BetterPlayerEventType.progress) {
// //       Duration? duration =
// //           _currentController?.videoPlayerController?.value.duration;
// //       Duration? position =
// //           _currentController?.videoPlayerController?.value.position;

// //       if (duration != null && position != null) {
// //         if (duration - position <= const Duration(seconds: 15)) {
// //           if (!_showChoices &&
// //               widget.storyNodes[_currentNodeIndex].options.length > 1) {
// //             setState(() {
// //               _showChoices = true;
// //             });
// //             _startTimer();
// //           }
// //         }
// //       }
// //     }
// //   }

// //   void _safelyRemoveEventListener(BetterPlayerController controller) {
// //     try {
// //       // Create a copy of the listeners to avoid concurrent modification
// //       final listeners = List.from(controller.eventListeners);
// //       for (final listener in listeners) {
// //         controller.removeEventsListener(listener);
// //       }
// //     } catch (e) {
// //       print("Error removing event listeners: $e");
// //     }
// //   }

// //   void _startTimer() {
// //     const timerDuration = Duration(seconds: 15);
// //     const timerInterval = Duration(milliseconds: 50);
// //     var elapsed = Duration.zero;

// //     Timer.periodic(timerInterval, (timer) {
// //       if (_isDisposed) {
// //         timer.cancel();
// //         return;
// //       }

// //       if (mounted) {
// //         setState(() {
// //           elapsed += timerInterval;
// //           _timerProgress =
// //               elapsed.inMilliseconds / timerDuration.inMilliseconds;
// //         });

// //         if (elapsed >= timerDuration) {
// //           timer.cancel();
// //           _transitionToNextScene();
// //         }
// //       } else {
// //         timer.cancel();
// //       }
// //     });
// //   }

// //     Future<void> _transitionToNextScene() async {
// //     try {
// //       if (_isEnded || widget.storyNodes.length <= _currentNodeIndex + 1) {
// //         if (!_isDialogVisible) {
// //           await _showEndDialog();
// //           setState(() {
// //             _isEnded = true;
// //             _isDialogVisible = true;
// //           });
// //         }
// //         return;
// //       }

// //       if (_isTransitioning || _isDisposed) return;

// //       setState(() {
// //         _isTransitioning = true;
// //         _showChoices = false;
// //       });

// //       int nextNodeIndex;

// //       if (widget.storyNodes[_currentNodeIndex].options.isNotEmpty) {
// //         _selectedOptionIndex = _selectedOptionIndex.clamp(0, widget.storyNodes[_currentNodeIndex].options.length - 1);
// //         nextNodeIndex = widget.storyNodes.indexWhere((node) =>
// //             node.videoUrl == widget.storyNodes[_currentNodeIndex].options[_selectedOptionIndex].videoUrl);
// //       } else {
// //         nextNodeIndex = _currentNodeIndex + 1;
// //       }

// //       if (nextNodeIndex != -1 && nextNodeIndex < widget.storyNodes.length) {
// //         _currentNodeIndex = nextNodeIndex;

// //         // Safely remove event listeners
// //         // _safelyRemoveEventListener(_currentController!);

// //         // Swap controllers
// //         _currentController = _nextController;
// //         _currentController?.play();

// //         if (_currentController!.eventListeners.isEmpty) {
// //           _currentController?.addEventsListener(_onPlayerEvent);
// //         }

// //         // Prepare next controller
// //         if (_currentNodeIndex + 1 < widget.storyNodes.length) {
// //           _nextController = await _initializeController(
// //             widget.storyNodes[_currentNodeIndex + 1].videoUrl,
// //             widget.storyNodes[_currentNodeIndex + 1].isLocalVideo,
// //           );
// //         } else {
// //           _nextController = null;
// //         }

// //         // Transition audio
// //         // await _audioPlayer.seek(Duration.zero, index: _currentNodeIndex);
// //       } else {
// //         print('No next node found');
// //         _isEnded = true;
// //       }

// //       setState(() {
// //         _isTransitioning = false;
// //       });
// //     } catch (e) {
// //       print('Error during transition: $e');
// //       setState(() {
// //         _isTransitioning = false;
// //       });
// //     }
// //   }
// //   Future<void> _showEndDialog() async {
// //     await showDialog(
// //       context: context,
// //       barrierDismissible: false,
// //       builder: (BuildContext context) {
// //         return AlertDialog(
// //           title: const Text('Interactive Vision Ended'),
// //           content:
// //               const Text('You have reached the end of the interactive vision.'),
// //           actions: <Widget>[
// //             TextButton(
// //               child: const Text('OK'),
// //               onPressed: () {
// //                 Navigator.of(context).pop();
// //                 Navigator.of(context).pop();
// //               },
// //             ),
// //           ],
// //         );
// //       },
// //     );
// //   }

// //   void _togglePlayPause() {
// //     if (_isDisposed) return;

// //     setState(() {
// //       _isVideoPlaying = !_isVideoPlaying;
// //       if (_isVideoPlaying) {
// //         _currentController?.play();
// //         _audioPlayer.play();
// //       } else {
// //         _currentController?.pause();
// //         _audioPlayer.pause();
// //       }
// //     });
// //   }

// //   void _rewind() {
// //     final currentPosition =
// //         _currentController?.videoPlayerController?.value.position;
// //     if (currentPosition != null) {
// //       final newPosition = currentPosition - const Duration(seconds: 10);
// //       _currentController
// //           ?.seekTo(newPosition < Duration.zero ? Duration.zero : newPosition);
// //       _audioPlayer
// //           .seek(newPosition < Duration.zero ? Duration.zero : newPosition);
// //     }
// //   }

// //   @override
// //   Widget build(BuildContext context) {
// //     return Scaffold(
// //       backgroundColor: Colors.black,
// //       extendBodyBehindAppBar: true,
// //       extendBody: true,
// //       body: SafeArea(
// //         top: false,
// //         bottom: false,
// //         child: Stack(
// //           children: [
// //             Center(
// //               child: AspectRatio(
// //                 aspectRatio: 16 / 9,
// //                 child: _currentController != null
// //                     ? BetterPlayer(controller: _currentController!)
// //                     : Container(),
// //               ),
// //             ),
// //             if (_showChoices)
// //               Positioned(
// //                 left: 0,
// //                 right: 0,
// //                 bottom: 36,
// //                 child: ChoiceCard(
// //                   poll: Poll(
// //                     pk: 0,
// //                     question: widget.storyNodes[_currentNodeIndex].question,
// //                     items: widget.storyNodes[_currentNodeIndex].options
// //                         .map((option) => PollItem(
// //                             text: option.text, percentage: 0, votes: 0))
// //                         .toList(),
// //                     totalVotes: 0,
// //                   ),
// //                   onVote: (index) {
// //                     setState(() {
// //                       _selectedOptionIndex = index;
// //                     });
// //                   },
// //                   timerProgress: _timerProgress,
// //                   selectedIndex: _selectedOptionIndex,
// //                 ),
// //               ),
// //             Positioned(
// //               top: 40,
// //               left: 16,
// //               child: IconButton(
// //                 icon: const Icon(Icons.arrow_back, color: Colors.white),
// //                 onPressed: () => Navigator.of(context).pop(),
// //               ),
// //             ),
// //             Positioned(
// //               top: 40,
// //               right: 16,
// //               child: SquareIconTextButton(
// //                 icon: const Icon(Icons.replay_10, color: Colors.white),
// //                 text: 'Rewind',
// //                 onPressed: _rewind,
// //                 size: 50,
// //                 color: primaryColorLight,
// //               ),
// //             ),
// //             GestureDetector(
// //               onTap: _togglePlayPause,
// //               child: Container(
// //                 color: Colors.transparent,
// //                 width: double.infinity,
// //                 height: double.infinity,
// //               ),
// //             ),
// //           ],
// //         ),
// //       ),
// //     );
// //   }

// //   @override
// //   void dispose() {
// //     _isDisposed = true;
// //     _currentController?.dispose();
// //     _nextController?.dispose();
// //     _audioPlayer.dispose();
// //     super.dispose();
// //   }
// // }

// // class ChoiceCard extends StatelessWidget {
// //   final Poll poll;
// //   final Function(int) onVote;
// //   final double timerProgress;
// //   final int selectedIndex;

// //   const ChoiceCard({
// //     super.key,
// //     required this.poll,
// //     required this.onVote,
// //     required this.timerProgress,
// //     required this.selectedIndex,
// //   });

// //   @override
// //   Widget build(BuildContext context) {
// //     return Card(
// //       margin: const EdgeInsets.all(16),
// //       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
// //       child: Column(
// //         mainAxisSize: MainAxisSize.min,
// //         children: [
// //           LinearProgressIndicator(
// //             value: 1 - timerProgress,
// //             backgroundColor: Colors.grey[200],
// //             valueColor: const AlwaysStoppedAnimation<Color>(Colors.green),
// //           ),
// //           Padding(
// //             padding: const EdgeInsets.all(16),
// //             child: Column(
// //               crossAxisAlignment: CrossAxisAlignment.start,
// //               children: [
// //                 Text(
// //                   poll.question,
// //                   style: Theme.of(context)
// //                       .textTheme
// //                       .titleLarge
// //                       ?.copyWith(fontFamily: 'GilroySemiBold'),
// //                 ),
// //                 const SizedBox(height: 16),
// //                 ...poll.items.asMap().entries.map((entry) {
// //                   int index = entry.key;
// //                   PollItem item = entry.value;
// //                   return GestureDetector(
// //                     onTap: () => onVote(index),
// //                     child: Container(
// //                       margin: const EdgeInsets.only(bottom: 12),
// //                       child: Stack(
// //                         children: [
// //                           ClipRRect(
// //                             borderRadius: BorderRadius.circular(8),
// //                             child: LinearProgressIndicator(
// //                               value: index == selectedIndex ? 1 : 0,
// //                               backgroundColor: Colors.grey[200],
// //                               valueColor: const AlwaysStoppedAnimation<Color>(
// //                                   Colors.green),
// //                               minHeight: 48,
// //                             ),
// //                           ),
// //                           Positioned.fill(
// //                             child: Padding(
// //                               padding: const EdgeInsets.symmetric(
// //                                   horizontal: 12, vertical: 8),
// //                               child: Row(
// //                                 mainAxisAlignment:
// //                                     MainAxisAlignment.spaceBetween,
// //                                 children: [
// //                                   Expanded(
// //                                     child: Text(
// //                                       item.text,
// //                                       style: Theme.of(context)
// //                                           .textTheme
// //                                           .bodyLarge
// //                                           ?.copyWith(
// //                                             fontFamily: 'GilroyMedium',
// //                                             color: Colors.black87,
// //                                           ),
// //                                       overflow: TextOverflow.ellipsis,
// //                                     ),
// //                                   ),
// //                                   if (index == selectedIndex)
// //                                     const Icon(Icons.check_circle,
// //                                         color: Colors.green),
// //                                 ],
// //                               ),
// //                             ),
// //                           ),
// //                         ],
// //                       ),
// //                     ),
// //                   );
// //                 }),
// //               ],
// //             ),
// //           ),
// //         ],
// //       ),
// //     );
// //   }
// // }

// class StoryNode {
//   final String videoUrl;
//   final List<StoryOption> options;
//   final bool isLocalVideo;
//   final String question;

//   StoryNode({
//     required this.videoUrl,
//     this.options = const [], // Default to an empty list
//     this.isLocalVideo = true,
//     this.question = '', // Provide a default empty string
//   });
// }

// class StoryOption {
//   final String text;
//   final String videoUrl;
//   final bool isLocalVideo;

//   StoryOption(
//       {required this.text, required this.videoUrl, this.isLocalVideo = true});
// }

// class ChoiceCard extends StatelessWidget {
//   final Poll poll;
//   final Function(int) onVote;
//   final double timerProgress;
//   final int selectedIndex;

//   const ChoiceCard({
//     super.key,
//     required this.poll,
//     required this.onVote,
//     required this.timerProgress,
//     required this.selectedIndex,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Card(
//       margin: const EdgeInsets.all(16),
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           LinearProgressIndicator(
//             value: 1 - timerProgress,
//             backgroundColor: Colors.grey[200],
//             valueColor: const AlwaysStoppedAnimation<Color>(Colors.green),
//           ),
//           Padding(
//             padding: const EdgeInsets.all(16),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   poll.question,
//                   style: Theme.of(context)
//                       .textTheme
//                       .titleLarge
//                       ?.copyWith(fontFamily: 'GilroySemiBold'),
//                 ),
//                 const SizedBox(height: 16),
//                 ...poll.items.asMap().entries.map((entry) {
//                   int index = entry.key;
//                   PollItem item = entry.value;
//                   return GestureDetector(
//                     onTap: () => onVote(index),
//                     child: Container(
//                       margin: const EdgeInsets.only(bottom: 12),
//                       child: Stack(
//                         children: [
//                           ClipRRect(
//                             borderRadius: BorderRadius.circular(8),
//                             child: LinearProgressIndicator(
//                               value: index == selectedIndex ? 1 : 0,
//                               backgroundColor: Colors.grey[200],
//                               valueColor: const AlwaysStoppedAnimation<Color>(
//                                   Colors.green),
//                               minHeight: 48,
//                             ),
//                           ),
//                           Positioned.fill(
//                             child: Padding(
//                               padding: const EdgeInsets.symmetric(
//                                   horizontal: 12, vertical: 8),
//                               child: Row(
//                                 mainAxisAlignment:
//                                     MainAxisAlignment.spaceBetween,
//                                 children: [
//                                   Expanded(
//                                     child: Text(
//                                       item.text,
//                                       style: Theme.of(context)
//                                           .textTheme
//                                           .bodyLarge
//                                           ?.copyWith(
//                                             fontFamily: 'GilroyMedium',
//                                             color: Colors.black87,
//                                           ),
//                                       overflow: TextOverflow.ellipsis,
//                                     ),
//                                   ),
//                                   if (index == selectedIndex)
//                                     const Icon(Icons.check_circle,
//                                         color: Colors.green),
//                                 ],
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   );
//                 }),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }