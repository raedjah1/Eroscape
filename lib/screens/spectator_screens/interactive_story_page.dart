import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:pov/models/poll.dart';
import 'package:pov/themes/constants.dart';
import 'package:pov/utils/vr_video_player.dart';
import 'package:pov/widgets/buttons/SquaredIconTextButton.dart';
import 'package:video_player_extra/video_player.dart';
import 'package:pov/models/story_node.dart';
import 'package:pov/models/story_option.dart';
import 'package:pov/widgets/visions/vision_controls.dart';
import 'package:pov/widgets/visions/vision_action_buttons.dart';
import 'package:pov/models/visions.dart';

/// Internal model that matches the working example's structure
class _InternalStoryNode {
  final String id;
  final String videoUrl;
  final List<_InternalStoryOption> options;
  final bool isLocalVideo;
  final String question;

  _InternalStoryNode({
    required this.id,
    required this.videoUrl,
    this.options = const [],
    this.isLocalVideo = true,
    this.question = '',
  });

  // Create a new instance with updated video info
  _InternalStoryNode copyWith({
    String? videoUrl,
    bool? isLocalVideo,
  }) {
    return _InternalStoryNode(
      id: id,
      videoUrl: videoUrl ?? this.videoUrl,
      isLocalVideo: isLocalVideo ?? this.isLocalVideo,
      question: question,
      options: options,
    );
  }
}

class _InternalStoryOption {
  final String text;
  final String nextNodeId;

  _InternalStoryOption({
    required this.text,
    required this.nextNodeId,
  });
}

/// Shows poll-like branching choices.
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
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LinearProgressIndicator(
            value: 1 - timerProgress,
            backgroundColor:
                Theme.of(context).colorScheme.surfaceContainerHighest,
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
                  final index = entry.key;
                  final item = entry.value;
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
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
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
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                          ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (index == selectedIndex)
                                    Icon(
                                      Icons.check_circle,
                                      color:
                                          Theme.of(context).colorScheme.primary,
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

/// The main page for playing an interactive, branching-story video.
/// Uses three video controllers (old/current/next) but displays only
/// two video players so we can swap between them. Rewind will go
/// back to the old controller, and next is preloaded to transition 50ms
/// before the current video ends.
class InteractiveVisionStoryPage extends StatefulWidget {
  final List<StoryNode> storyNodes;
  final String aspectRatio;
  final String stereoMapping;
  final String videoStyle;

  const InteractiveVisionStoryPage({
    Key? key,
    required this.storyNodes,
    required this.aspectRatio,
    required this.stereoMapping,
    required this.videoStyle,
  }) : super(key: key);

  @override
  _InteractiveVisionStoryPageState createState() =>
      _InteractiveVisionStoryPageState();
}

class _InteractiveVisionStoryPageState
    extends State<InteractiveVisionStoryPage> {
  // Convert the external model to internal model
  late final List<_InternalStoryNode> _internalNodes;
  
  @override
  void initState() {
    super.initState();
    _internalNodes = _convertToInternalModel(widget.storyNodes);
    _initAudioPlaylist();
    _initCurrentVideo();
  }

  List<_InternalStoryNode> _convertToInternalModel(List<StoryNode> externalNodes) {
    final List<_InternalStoryNode> result = [];
    
    for (var i = 0; i < externalNodes.length; i++) {
      final node = externalNodes[i];
      
      // Get the first option's video URL for initial setup
      final firstOption = node.options.isNotEmpty ? node.options.first : null;
      final videoUrl = firstOption?.videoUrl ?? '';
      final isLocalVideo = firstOption?.isLocalVideo ?? true;
      
      result.add(_InternalStoryNode(
        id: node.id,
        videoUrl: videoUrl,
        isLocalVideo: isLocalVideo,
        question: node.question,
        options: node.options.map((opt) => _InternalStoryOption(
          text: opt.text,
          nextNodeId: opt.nextNodeId ?? '',
        )).toList(),
      ));
    }
    
    return result;
  }

  // We'll store references to three controllers:
  VideoPlayerController? _oldController;
  VideoPlayerController? _currentController;
  VideoPlayerController? _nextController;

  final AudioPlayer _audioPlayer = AudioPlayer();

  // Basic state/cues
  int _currentNodeIndex = 0;
  int _selectedOptionIndex = 0;
  bool _isDisposed = false;
  bool _isEnded = false;
  bool _isTransitioning = false;
  bool _showChoices = false;
  double _timerProgress = 0.0;
  Timer? _currentTimer;

  // For UI display: 0 => show old controller, 1 => show current controller
  // We'll default to 1 to show the current controller on load
  int _activePlayerIndex = 1;

  // Keep track if the next video is already playing for partial overlap
  bool _nextHasStartedPlaying = false;

  /// Load an audio playlist for all storyline clips
  void _initAudioPlaylist() {
    final children = widget.storyNodes
        .expand((node) => node.options)  // Get all options from all nodes
        .where((option) => option.videoUrl.isNotEmpty)
        .map((option) => option.isLocalVideo
            ? AudioSource.file(option.videoUrl)
            : AudioSource.uri(Uri.parse(option.videoUrl)))
        .toList();

    if (children.isEmpty) return;

    final playlist = ConcatenatingAudioSource(
      children: children,
      useLazyPreparation: true,
      shuffleOrder: DefaultShuffleOrder(),
    );

    _audioPlayer
        .setAudioSource(
          playlist,
          initialIndex: 0,
          initialPosition: Duration.zero,
        )
        .catchError((e) => debugPrint("Error setting audio source: $e"));
  }

  /// Initialize the first/current video
  Future<void> _initCurrentVideo() async {
    if (_isDisposed || _internalNodes.isEmpty) return;

    // If no first node URL, mark ended
    if (_internalNodes[0].videoUrl.isEmpty) {
      setState(() => _isEnded = true);
      return;
    }

    try {
      _currentController = await _createController(
        _internalNodes[0].videoUrl,
        _internalNodes[0].isLocalVideo,
      );
      _currentController?.addListener(_videoListener);
      _currentController?.play();
      _currentController?.setVolume(0);
      _audioPlayer.seek(Duration.zero, index: 0).then((_) => _audioPlayer.play());

      // Preload second node
      if (_internalNodes.length > 1) {
        _setupNextController(1);
      }
      setState(() {});
    } catch (e) {
      debugPrint("Error initializing first video: $e");
    }
  }

  /// Utility to build & initialize a video controller
  Future<VideoPlayerController> _createController(
      String url, bool isLocal) async {
    if (url.isEmpty) {
      throw Exception("Empty URL for video");
    }
    final controller = isLocal
        ? VideoPlayerController.file(
            File(url),
            videoPlayerOptions: VideoPlayerOptions(
              mixWithOthers: true,
              mediaFormat: _vrMediaFormat(),
            ),
          )
        : VideoPlayerController.network(
            url,
            videoPlayerOptions: VideoPlayerOptions(
              mixWithOthers: true,
              mediaFormat: _vrMediaFormat(),
            ),
          );

    await controller.initialize();
    if (!controller.value.isInitialized) {
      throw Exception("Controller not initialized");
    }
    controller.setVolume(0);
    return controller;
  }

  /// Preload next controller for the node with nextNodeIndex
  Future<void> _setupNextController(int nextNodeIndex) async {
    if (nextNodeIndex < 0 || nextNodeIndex >= _internalNodes.length) return;
    _nextController?.dispose();
    _nextController = null;

    final nextNode = _internalNodes[nextNodeIndex];
    if (nextNode.videoUrl.isEmpty) return;

    try {
      _nextController = await _createController(
        nextNode.videoUrl,
        nextNode.isLocalVideo,
      );
      _nextController?.setVolume(0);
    } catch (e) {
      debugPrint("Error setting up next controller: $e");
    }
  }

  /// Listener for the current controller. We'll watch progress to:
  /// (1) reveal choices for branches,
  /// (2) start playing the next clip 50ms before the end for overlap,
  /// (3) transition to next scene if current ends,
  /// (4) handle an "ended" final node.
  void _videoListener() {
    if (_isDisposed || _currentController == null) return;

    final position = _currentController!.value.position;
    final duration = _currentController!.value.duration;
    if (duration <= Duration.zero) return;

    // If we've ended, do nothing.
    if (_isEnded) {
      if (position >= duration) {
        _showEndDialog(); // in case it's truly the last
      }
      return;
    }

    // Reveal branching choices 15s before the end
    if (_internalNodes[_currentNodeIndex].options.isNotEmpty &&
        !_showChoices) {
      final difference = duration - position;
      if (difference <= const Duration(seconds: 15)) {
        setState(() => _showChoices = true);
        _startChoiceTimer();
      }
    }

    // Kick off the next controller 50ms before current ends (for overlap)
    if (_nextController != null &&
        !_isTransitioning &&
        !_nextHasStartedPlaying) {
      final difference = duration - position;
      if (difference <= const Duration(milliseconds: 50)) {
        // Start next clip
        _nextController!.play();
        _nextHasStartedPlaying = true;
        // Also prime next audio
        final nextIndex = _findNextNodeIndex();
        if (nextIndex < _internalNodes.length) {
          _audioPlayer.pause();
          _audioPlayer
              .seek(Duration.zero, index: nextIndex)
              .then((_) => _audioPlayer.play());
        }
      }
    }

    // If current is fully ended, transition
    if (position >= duration) {
      _currentTimer?.cancel();
      _transitionToNextScene();
    }
  }

  /// Starts a timer for the user to pick a branch choice. If they don't pick,
  /// automatically transitions when time is up.
  void _startChoiceTimer() {
    _currentTimer?.cancel();
    var elapsed = Duration.zero;
    const total = Duration(seconds: 15);
    const interval = Duration(milliseconds: 50);

    _currentTimer = Timer.periodic(interval, (timer) {
      if (_isDisposed) {
        timer.cancel();
        return;
      }
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        elapsed += interval;
        _timerProgress = elapsed.inMilliseconds / total.inMilliseconds;
      });

      if (elapsed >= total) {
        timer.cancel();
        _transitionToNextScene();
      }
    });
  }

  /// Figures out index of the next node we want to jump to.
  int _findNextNodeIndex() {
    final current = _internalNodes[_currentNodeIndex];
    if (current.options.isEmpty) {
      return _currentNodeIndex + 1;
    }
    // We have multiple branching options
    final nextId = current.options[_selectedOptionIndex].nextNodeId;
    final foundIndex = _internalNodes.indexWhere((node) => node.id == nextId);
    return foundIndex == -1 ? _currentNodeIndex + 1 : foundIndex;
  }

  /// Handle when user selects a choice
  void _handleChoiceSelected(int index) async {
    setState(() => _selectedOptionIndex = index);
    
    // Get the selected option's video URL from the original model
    final currentNode = _internalNodes[_currentNodeIndex];
    final originalNode = widget.storyNodes[_currentNodeIndex];
    final originalOption = originalNode.options[index];
    
    // Update the current node's video URL to match the selected option
    _internalNodes[_currentNodeIndex] = currentNode.copyWith(
      videoUrl: originalOption.videoUrl,
      isLocalVideo: originalOption.isLocalVideo,
    );

    // Find the index of this option in the flattened audio playlist
    int audioIndex = 0;
    for (var node in widget.storyNodes.take(_currentNodeIndex)) {
      audioIndex += node.options.length;
    }
    audioIndex += index;

    // Update audio to play the selected option's audio
    _audioPlayer.pause();
    await _audioPlayer.seek(Duration.zero, index: audioIndex);
    _audioPlayer.play();
    
    // Find and setup the next node
    final nextIndex = _findNextNodeIndex();
    if (nextIndex < _internalNodes.length) {
      await _setupNextController(nextIndex);
    }
  }

  /// Move to next node
  Future<void> _transitionToNextScene() async {
    if (_isDisposed || _isTransitioning) return;

    // If there's no further node to show, end
    final nextNodeIndex = _findNextNodeIndex();
    if (nextNodeIndex >= _internalNodes.length) {
      setState(() => _isEnded = true);
      _showEndDialog();
      return;
    }

    setState(() {
      _isTransitioning = true;
      _showChoices = false;
      _timerProgress = 0.0;
    });

    // Calculate the audio index for the next node's first option
    int audioIndex = 0;
    for (var node in widget.storyNodes.take(nextNodeIndex)) {
      audioIndex += node.options.length;
    }

    // Swap controllers and update state
    _currentController?.removeListener(_videoListener);
    _oldController?.dispose();
    _oldController = _currentController;
    _currentController = _nextController;
    _nextController = null;
    _currentNodeIndex = nextNodeIndex;
    _nextHasStartedPlaying = false;
    _selectedOptionIndex = 0;

    // Switch to show current player
    _activePlayerIndex = 1;

    // Setup new current controller
    if (_currentController != null) {
      _currentController!.addListener(_videoListener);
      _currentController!.play();
      
      // Update audio
      _audioPlayer.pause();
      await _audioPlayer.seek(Duration.zero, index: audioIndex);
      _audioPlayer.play();
    } else {
      setState(() => _isEnded = true);
      _showEndDialog();
      setState(() => _isTransitioning = false);
      return;
    }

    // Preload next node
    if (_currentNodeIndex + 1 < _internalNodes.length) {
      await _setupNextController(_currentNodeIndex + 1);
    }

    setState(() => _isTransitioning = false);
  }

  /// Rewind to old node. That means we discard the current's changes,
  /// and bring old back as the "current." For audio, we seek to old node's index.
  void _rewind() {
    if (_oldController == null) return;
    if (_currentController == null) return;

    // Pause the current first
    _currentController?.pause();
    _audioPlayer.pause();

    // Swap so current <-> old
    final temp = _currentController;
    _currentController = _oldController;
    _oldController = temp;

    // Show the old in the UI
    _activePlayerIndex = 0;

    // For safety, reset the old controller's position to zero
    _currentController?.seekTo(Duration.zero);
    _currentController?.play();

    // Sync audio with the node's index. We need to figure out which index
    // it corresponds to. In a real scenario, you'd also track the old node index.
    // For simplicity, let's just decrement the currentNodeIndex if possible:
    if (_currentNodeIndex > 0) {
      _currentNodeIndex--;
    }
    _audioPlayer
        .seek(Duration.zero, index: _currentNodeIndex)
        .then((_) => _audioPlayer.play());
  }

  /// VR media format for video_player_extra
  int _vrMediaFormat() {
    final ratio = widget.aspectRatio;
    final stereo = widget.stereoMapping;
    if (ratio == 'VR180') {
      if (stereo == 'Side By Side') {
        return MediaFormat.VR3D180_SBS;
      } else if (stereo == 'Top Bottom') {
        return MediaFormat.VR3D180_OU;
      }
      return MediaFormat.VR2D180;
    } else if (ratio == 'VR360') {
      if (stereo == 'Side By Side') {
        return MediaFormat.VR3D360_SBS;
      } else if (stereo == 'Top Bottom') {
        return MediaFormat.VR3D360_OU;
      }
      return MediaFormat.VR2D360;
    }
    return MediaFormat.STANDARD;
  }

  /// Show final "end-of-story" dialog
  Future<void> _showEndDialog() async {
    if (_isDisposed || _isEnded == false) return;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Interactive Vision Ended',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        content: const Text('You have reached the end of the interactive vision.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  /// Toggles the current player & audio
  void _togglePlayPause() {
    if (_isDisposed || _currentController == null) return;
    final isPlaying = _currentController!.value.isPlaying;
    setState(() {
      if (isPlaying) {
        _currentController?.pause();
        _audioPlayer.pause();
      } else {
        _currentController?.play();
        _audioPlayer.play();
      }
    });
  }

  /// Create Vision object for action buttons
  Vision _createDummyVision(_InternalStoryNode node) {
    return Vision(
      pk: int.tryParse(node.id) ?? _currentNodeIndex,
      title: node.question,
      thumbnail: 'assets/images/placeholder.png',
      url: node.videoUrl,
      description: node.question,
      views: 0,
      createdAt: DateTime.now(),
      aspectRatio: widget.aspectRatio,
      stereoMapping: widget.stereoMapping,
      likes: 0,
      live: false,
      isInteractive: true,
      status: '',
      isLocked: false,
      isLiked: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    // If no more content and no end dialog shown, show fallback
    if (_isEnded) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(
          child: Text("No more content. Thanks for watching!"),
        ),
      );
    }

    final currentNode = _internalNodes[_currentNodeIndex];
    final dummyVision = _createDummyVision(currentNode);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      extendBodyBehindAppBar: true,
      extendBody: true,
      body: SafeArea(
        top: false,
        bottom: false,
        child: Stack(
          children: [
            // Two players in an IndexedStack: 0 => old, 1 => current
            IndexedStack(
              index: _activePlayerIndex,
              children: [
                _buildVideoPlayer(_oldController),
                _buildVideoPlayer(_currentController),
              ],
            ),

            // Vision Controls
            if (_currentController != null && !_isEnded)
              Positioned(
                left: 0,
                right: 0,
                bottom: _showChoices ? 200 : 36,
                child: VisionControls(
                  controller: _currentController!,
                  onClose: () => Navigator.of(context).pop(),
                  onPlayPause: _togglePlayPause,
                  isLive: false,
                ),
              ),

            // Vision Action Buttons
            Positioned(
              right: 16,
              top: MediaQuery.of(context).size.height * 0.15,
              child: VisionActionButtons(
                vision: dummyVision,
                onInfoPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(currentNode.question)),
                  );
                },
                onSharePressed: () {
                  // Implement share functionality
                },
                onPollPressed: () {
                  if (currentNode.options.isNotEmpty && !_showChoices) {
                    setState(() => _showChoices = true);
                    _startChoiceTimer();
                  }
                },
                onVRPressed: () {
                  // Handle VR mode toggle
                },
              ),
            ),

            // If we have branching choices showing:
            if (_showChoices && !_isTransitioning)
              Positioned(
                left: 0,
                right: 0,
                bottom: 36,
                child: ChoiceCard(
                  poll: Poll(
                    pk: 0,
                    question: currentNode.question,
                    items: currentNode.options
                        .map((option) => PollItem(
                              text: option.text,
                              percentage: 0,
                              votes: 0,
                              selected: false,
                            ))
                        .toList(),
                    totalVotes: 0,
                  ),
                  onVote: _handleChoiceSelected,
                  timerProgress: _timerProgress,
                  selectedIndex: _selectedOptionIndex,
                ),
              ),

            // Back button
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

            // Rewind button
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
      return const SizedBox.expand();
    }

    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: controller.value.size.width,
          height: controller.value.size.height,
          child: VRVideoPlayer(
            controller: controller,
            mediaFormat: _vrMediaFormat(),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _isDisposed = true;
    _currentTimer?.cancel();
    _oldController?.dispose();
    _currentController?.dispose();
    _nextController?.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }
}
