import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:pov/models/poll.dart';
import 'package:pov/themes/constants.dart';

class InteractiveStoryPage extends StatefulWidget {
  final List<StoryNode> storyNodes;

  const InteractiveStoryPage({Key? key, required this.storyNodes}) : super(key: key);

  @override
  _InteractiveStoryPageState createState() => _InteractiveStoryPageState();
}

class _InteractiveStoryPageState extends State<InteractiveStoryPage> with TickerProviderStateMixin {
  VideoPlayerController? _currentController;
  VideoPlayerController? _nextController;
  List<VideoPlayerController> _optionControllers = [];
  int _currentNodeIndex = 0;
  bool _showChoices = false;
  int _selectedOptionIndex = 0;
  double _timerProgress = 0.0;
  bool _isVideoPlaying = true;
  bool _isTransitioning = false;
  bool _isDisposed = false;
  late AnimationController _crossFadeController;
  late Animation<double> _currentVideoOpacity;
  late Animation<double> _nextVideoOpacity;

  @override
  void initState() {
    super.initState();
    _crossFadeController = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _currentVideoOpacity = Tween<double>(begin: 1, end: 0).animate(_crossFadeController);
    _nextVideoOpacity = Tween<double>(begin: 0, end: 1).animate(_crossFadeController);
    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    if (_isDisposed) return;

    try {
      print("Initializing video: ${widget.storyNodes[_currentNodeIndex].videoUrl}");

      _currentController = await _initializeController(widget.storyNodes[_currentNodeIndex].videoUrl, widget.storyNodes[_currentNodeIndex].isLocalVideo);
      _currentController?.play();
      _currentController?.addListener(_videoListener);

      _optionControllers = await Future.wait(
        widget.storyNodes[_currentNodeIndex].options.map((option) => 
          _initializeController(option.videoUrl, option.isLocalVideo)
        )
      );

      if (_currentNodeIndex + 1 < widget.storyNodes.length) {
        _nextController = await _initializeController(
          widget.storyNodes[_currentNodeIndex + 1].videoUrl,
          widget.storyNodes[_currentNodeIndex + 1].isLocalVideo
        );
      }

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      print("Error initializing video: $e");
    }
  }

  Future<VideoPlayerController> _initializeController(String url, bool isLocal) async {
    final controller = isLocal
        ? VideoPlayerController.file(File(url))
        : VideoPlayerController.network(url);
    await controller.initialize();
    return controller;
  }

  void _videoListener() {
    if (_isDisposed || _currentController == null) return;

    if (_currentController!.value.position >= _currentController!.value.duration - const Duration(seconds: 15)) {
      if (!_showChoices && widget.storyNodes[_currentNodeIndex].options.length > 1) {
        setState(() {
          _showChoices = true;
        });
        _startTimer();
      }
    }

    if (_currentController!.value.position >= _currentController!.value.duration) {
      _transitionToNextScene();
    }
  }

  void _startTimer() {
    const timerDuration = Duration(seconds: 15);
    final timerInterval = Duration(milliseconds: 50);
    var elapsed = Duration.zero;

    Timer.periodic(timerInterval, (timer) {
      if (_isDisposed) {
        timer.cancel();
        return;
      }

      if (mounted) {
        setState(() {
          elapsed += timerInterval;
          _timerProgress = elapsed.inMilliseconds / timerDuration.inMilliseconds;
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

  Future<void> _transitionToNextScene() async {
    if (_isTransitioning || _isDisposed) return;
    _isTransitioning = true;

    setState(() {
      _showChoices = false;
    });

    _currentController?.removeListener(_videoListener);

    _nextController = _optionControllers[_selectedOptionIndex];
    _nextController?.play();

    await _crossFadeController.forward();

    _currentController?.pause();
    await _currentController?.dispose();

    if (_currentNodeIndex + 1 < widget.storyNodes.length) {
      _currentNodeIndex++;
      _currentController = _nextController;
      _currentController?.addListener(_videoListener);

      await _initializeVideo();
    } else {
      // Story ended
      if (mounted) Navigator.of(context).pop();
      return;
    }

    await _crossFadeController.reverse();
    _isTransitioning = false;
  }

  void _togglePlayPause() {
    if (_isDisposed || _currentController == null) return;

    setState(() {
      _isVideoPlaying = !_isVideoPlaying;
      _isVideoPlaying ? _currentController?.play() : _currentController?.pause();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Stack(
            children: [
              FadeTransition(
                opacity: _currentVideoOpacity,
                child: _buildVideoPlayer(_currentController),
              ),
              FadeTransition(
                opacity: _nextVideoOpacity,
                child: _buildVideoPlayer(_nextController),
              ),
            ],
          ),
          if (_showChoices)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: ChoiceCard(
                poll: Poll(
                  pk: 0,
                  question: widget.storyNodes[_currentNodeIndex].question,
                  items: widget.storyNodes[_currentNodeIndex].options
                      .map((option) => PollItem(text: option.text, percentage: 0, votes: 0))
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
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoPlayer(VideoPlayerController? controller) {
    return GestureDetector(
      onTap: _togglePlayPause,
      child: Center(
        child: controller != null && controller.value.isInitialized
            ? AspectRatio(
                aspectRatio: controller.value.aspectRatio,
                child: VideoPlayer(controller),
              )
            : const CircularProgressIndicator(),
      ),
    );
  }

  @override
  void dispose() {
    _isDisposed = true;
    _currentController?.dispose();
    _nextController?.dispose();
    for (var controller in _optionControllers) {
      controller.dispose();
    }
    _crossFadeController.dispose();
    super.dispose();
  }
}

class ChoiceCard extends StatelessWidget {
  final Poll poll;
  final Function(int) onVote;
  final double timerProgress;
  final int selectedIndex;

  const ChoiceCard({
    Key? key,
    required this.poll,
    required this.onVote,
    required this.timerProgress,
    required this.selectedIndex,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LinearProgressIndicator(
            value: 1 - timerProgress,
            backgroundColor: Colors.grey[200],
            valueColor: AlwaysStoppedAnimation<Color>(primaryColorLight),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  poll.question,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontFamily: 'GilroySemiBold'),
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
                              backgroundColor: Colors.grey[200],
                              valueColor: AlwaysStoppedAnimation<Color>(
                                  primaryColorLight),
                              minHeight: 48,
                            ),
                          ),
                          Positioned.fill(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.text,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyLarge
                                          ?.copyWith(
                                            fontFamily: 'GilroyMedium',
                                            color: Colors.black87,
                                          ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (index == selectedIndex)
                                    const Icon(Icons.check_circle,
                                        color: Colors.green),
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

class StoryNode {
  final String videoUrl;
  final List<StoryOption> options;
  final bool isLocalVideo;
  final String question;

  StoryNode({
    required this.videoUrl,
    required this.options,
    this.isLocalVideo = true,
    required this.question,
  });
}

class StoryOption {
  final String text;
  final String videoUrl;
  final bool isLocalVideo;

  StoryOption(
      {required this.text, required this.videoUrl, this.isLocalVideo = true});
}
