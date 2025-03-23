import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:pov/models/poll.dart';
import 'package:pov/themes/constants.dart';
import 'package:pov/utils/standard_video_player.dart';
import 'package:pov/utils/vr_video_player.dart';
import 'package:video_player/video_player.dart' as standard_player;
import 'package:video_player_extra/video_player.dart' as vr_player;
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
      color: Theme.of(context).colorScheme.surface.withOpacity(0.5),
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
  final bool isTesting;
  final bool isActive;

  const InteractiveVisionStoryPage({
    Key? key,
    required this.storyNodes,
    required this.aspectRatio,
    required this.stereoMapping,
    required this.videoStyle,
    required this.isTesting,
    this.isActive = true,
  }) : super(key: key);

  @override
  _InteractiveVisionStoryPageState createState() =>
      _InteractiveVisionStoryPageState();
}

class _InteractiveVisionStoryPageState
    extends State<InteractiveVisionStoryPage> {
  // Convert the external model to internal model
  late final List<_InternalStoryNode> _internalNodes;
  final List<_InternalStoryNode> _storyPath = [];

  dynamic _oldController;
  dynamic _currentController;
  dynamic _nextController;

  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isAudioBuffering = false;

  // Basic state/cues
  int _currentNodeIndex = 0;
  int _selectedOptionIndex = 0;
  bool _isDisposed = false;
  bool _isEnded = false;
  bool _isTransitioning = false;
  bool _showChoices = false;
  double _timerProgress = 0.0;
  Timer? _currentTimer;

  int _activePlayerIndex = 1;
  bool _nextHasStartedPlaying = false;

  // Add a list to track which indices should be removed
  final List<int> _indicesToRemove = [];

  // Add this field
  final ConcatenatingAudioSource _playlist = ConcatenatingAudioSource(
    children: [],
    useLazyPreparation: true,
    shuffleOrder: DefaultShuffleOrder(),
  );

  @override
  void initState() {
    super.initState();
    debugPrint('storyNodes: ${jsonEncode(widget.storyNodes)}');
    _internalNodes = _convertToInternalModel(widget.storyNodes);

    print('aspect ratio: ${widget.aspectRatio}');
    print('stereo mapping: ${widget.stereoMapping}');
    print('format: ${_vrMediaFormat()}');

    if (_internalNodes.isNotEmpty) {
      _storyPath.add(_internalNodes.first);
    }

    // Start with first node's audio
    if (_internalNodes.isNotEmpty && _internalNodes[0].videoUrl.isNotEmpty) {
      final audioSource = _internalNodes[0].isLocalVideo
          ? AudioSource.file(_internalNodes[0].videoUrl)
          : AudioSource.uri(Uri.parse(_internalNodes[0].videoUrl));
      _audioPlayer.setAudioSource(audioSource);
      _audioPlayer.play();
    }

    _initCurrentVideo();
  }

  List<_InternalStoryNode> _convertToInternalModel(List<StoryNode> externalNodes) {
    final List<_InternalStoryNode> result = [];
    
    for (var i = 0; i < externalNodes.length; i++) {
      final node = externalNodes[i];
      
      // Get the node's video URL
      final videoUrl = node.videoUrl ?? '';
      final isLocalVideo = node.isLocalVideo;
      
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
      _currentController?.setVolume(0.0); // Ensure video is muted since we use audio player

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
  Future<dynamic> _createController(
      String url, bool isLocal) async {
    if (url.isEmpty) {
      throw Exception("Empty URL for video");
    }

    dynamic controller;

    if(isLocal){
        controller = _vrMediaFormat() == vr_player.MediaFormat.STANDARD 
          ? standard_player.VideoPlayerController.file(File(url)) 
          : vr_player.VideoPlayerController.file(File(url), videoPlayerOptions: vr_player.VideoPlayerOptions(mediaFormat: _vrMediaFormat()));
    }
    else{
      controller = _vrMediaFormat() == vr_player.MediaFormat.STANDARD 
          ? standard_player.VideoPlayerController.network(url) 
          : vr_player.VideoPlayerController.network(url, videoPlayerOptions: vr_player.VideoPlayerOptions(mediaFormat: _vrMediaFormat()));
    }

    await controller.initialize();
    if (!controller.value.isInitialized) {
      throw Exception("Controller not initialized");
    }
    controller.setVolume(0.0);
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
      _nextController?.setVolume(0.0);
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
    if (!widget.isActive) return;
    final position = _currentController!.value.position;
    final duration = _currentController!.value.duration;
    if (duration <= Duration.zero) return;

    // Show choices 10s before end (changed from 15s)
    if (_internalNodes[_currentNodeIndex].options.length > 1 && !_showChoices) {
      final difference = duration - position;
      if (difference <= const Duration(seconds: 10)) {
        setState(() => _showChoices = true);
        _startChoiceTimer();
      }
    }

    // Mark indices to remove 2s before end (changed from 5s)
    if (_showChoices) {
      final difference = duration - position;
      if (difference <= const Duration(seconds: 2)) {
        setState(() => _showChoices = false);
        
        // Calculate indices to remove for unselected options
        final currentNode = widget.storyNodes[_currentNodeIndex];
        
        // Calculate base index for current node's options in playlist
        int baseIndex = 0;
        for (int i = 0; i < _currentNodeIndex; i++) {
          baseIndex += widget.storyNodes[i].options.length;
        }
        
        // Mark unselected options for removal
        for (int i = 0; i < currentNode.options.length; i++) {
          if (i != _selectedOptionIndex) {
            final indexToRemove = baseIndex + i;
            if (indexToRemove < _playlist.length && 
                !_indicesToRemove.contains(indexToRemove)) {
              _indicesToRemove.add(indexToRemove);
            }
          }
        }
      }
    }

    // Kick off the next clip at overlap point
    if (_nextController != null && !_isTransitioning && !_nextHasStartedPlaying) {
      final difference = duration - position;
      if (difference <= const Duration(milliseconds: 50)) {
        _nextController!.play();
        _nextHasStartedPlaying = true;
      }
    }

    // If current is fully ended, transition and remove marked indices
    if (position >= duration) {
      _currentTimer?.cancel();
      
      // Remove marked indices in reverse order to maintain correct indices
      _indicesToRemove.sort((a, b) => b.compareTo(a));
      for (final index in _indicesToRemove) {
        if (index < _playlist.length) {
          _playlist.removeAt(index);
        }
      }
      _indicesToRemove.clear();
      
      // Check if there is a next node
      int nextNodeIndex = _findNextNodeIndex();
      if (nextNodeIndex < 0 || nextNodeIndex >= _internalNodes.length) {
        setState(() {
          _isEnded = true;
        });
        // End overlay will display based on _isEnded
      } else {
        _transitionToNextScene();
      }
    }
  }

  /// Starts a timer for the user to pick a branch choice. If they don't pick,
  /// automatically transitions when time is up.
  void _startChoiceTimer() {
    _currentTimer?.cancel();
    var elapsed = Duration.zero;
    const total = Duration(seconds: 8); // Changed from 15s to 8s (10s - 2s = 8s total duration)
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
      // For nodes with no options, go to the next sequential node
      return _currentNodeIndex + 1;
    }
    // For nodes with options, find the selected option's next node
    final nextId = current.options[_selectedOptionIndex].nextNodeId;
    if (nextId.isEmpty) {
      // Empty nextId means this is an end
      return -1;
    }
    final foundIndex = _internalNodes.indexWhere((node) => node.id == nextId);
    if (foundIndex == -1) {
      print('Warning: Could not find next node with ID $nextId');
      return -1;
    }
    return foundIndex;
  }

  /// Handle when user selects a choice
  void _handleChoiceSelected(int index) async {
    if (!widget.isActive) return;
    setState(() => _selectedOptionIndex = index);

    final nextIndex = _findNextNodeIndex();
    if (nextIndex < _internalNodes.length) {
      await _setupNextController(nextIndex);
    }
  }

  /// Move to next node
  Future<void> _transitionToNextScene() async {
    if (_isDisposed || _isTransitioning) return;

    final nextNodeIndex = _findNextNodeIndex();
    
    // Assume nextNodeIndex is valid since _videoListener handles the end case
    setState(() {
      _isTransitioning = true;
      _showChoices = false;
      _timerProgress = 0.0;
    });

    _storyPath.add(_internalNodes[nextNodeIndex]);

    // Set audio for the next node
    final nextNode = _internalNodes[nextNodeIndex];
    final currentNode = _internalNodes[_currentNodeIndex];
    final selectedOption = currentNode.options[_selectedOptionIndex];
    
    // Play selected option video if available, otherwise play next node video
    final videoToPlay = selectedOption.nextNodeId.isEmpty && currentNode.options.isNotEmpty 
        ? widget.storyNodes[int.parse(selectedOption.nextNodeId)].videoUrl
        : nextNode.videoUrl;
        
    if (videoToPlay != null && videoToPlay.isNotEmpty) {
      final isLocalVideo = selectedOption.nextNodeId.isEmpty && currentNode.options.isNotEmpty
          ? widget.storyNodes[int.parse(selectedOption.nextNodeId)].isLocalVideo
          : nextNode.isLocalVideo;
          
      final audioSource = isLocalVideo
          ? AudioSource.file(videoToPlay)
          : AudioSource.uri(Uri.parse(videoToPlay));
      await _audioPlayer.setAudioSource(audioSource);
      _audioPlayer.play();
    }

    // Rest of transition code...
    _currentController?.removeListener(_videoListener);
    _oldController?.dispose();
    _oldController = _currentController;
    _currentController = _nextController;
    _nextController = null;
    _currentNodeIndex = nextNodeIndex;
    _nextHasStartedPlaying = false;
    _selectedOptionIndex = 0;
    _activePlayerIndex = 1;

    if (_currentController != null) {
      _currentController!.addListener(_videoListener);
      _currentController!.play();
    } else {
      setState(() => _isEnded = true);
      // End overlay will display based on _isEnded
      setState(() => _isTransitioning = false);
      return;
    }

    if (_currentNodeIndex + 1 < _internalNodes.length) {
      await _setupNextController(_currentNodeIndex + 1);
    }

    setState(() => _isTransitioning = false);
  }

  /// VR media format for video_player_extra
  int _vrMediaFormat() {
    final ratio = widget.aspectRatio;
    final stereo = widget.stereoMapping;
    if (ratio == 'VR180') {
      if (stereo == 'Side By Side') {
        return vr_player.MediaFormat.VR3D180_SBS;
      } else if (stereo == 'Top Bottom') {
        return vr_player.MediaFormat.VR3D180_OU;
      }
      return vr_player.MediaFormat.VR2D180;
    } else if (ratio == 'VR360') {
      if (stereo == 'Side By Side') {
        return vr_player.MediaFormat.VR3D360_SBS;
      } else if (stereo == 'Top Bottom') {
        return vr_player.MediaFormat.VR3D360_OU;
      }
      return vr_player.MediaFormat.VR2D360;
    }
    return vr_player.MediaFormat.STANDARD;
  }

  /// Restart the interactive story from the beginning
  Future<void> _restartStory() async {
    if (_isDisposed) return;
    
    // Clean up existing controllers
    _oldController?.dispose();
    _oldController = null;
    _currentController?.dispose();
    _currentController = null;
    _nextController?.dispose();
    _nextController = null;
    
    // Reset state variables
    setState(() {
      _currentNodeIndex = 0;
      _selectedOptionIndex = 0;
      _isEnded = false;
      _isTransitioning = false;
      _showChoices = false;
      _timerProgress = 0.0;
      _nextHasStartedPlaying = false;
      _activePlayerIndex = 1;
      _indicesToRemove.clear();
      
      // Reset story path
      _storyPath.clear();
      if (_internalNodes.isNotEmpty) {
        _storyPath.add(_internalNodes.first);
      }
    });
    
    // Start with first node's audio
    if (_internalNodes.isNotEmpty && _internalNodes[0].videoUrl.isNotEmpty) {
      final audioSource = _internalNodes[0].isLocalVideo
          ? AudioSource.file(_internalNodes[0].videoUrl)
          : AudioSource.uri(Uri.parse(_internalNodes[0].videoUrl));
      await _audioPlayer.setAudioSource(audioSource);
      _audioPlayer.play();
    }
    
    // Re-initialize the first video
    await _initCurrentVideo();
  }

  /// Toggles the current player & audio
  void _togglePlayPause() {
    if (!widget.isActive) return;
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
      storyNodes: widget.storyNodes,
    );
  }

  /// Handles seeking for both video and audio with proper buffering
  Future<void> _handleSeek(Duration position) async {
    if (_currentController == null) return;

    setState(() => _isAudioBuffering = true);

    try {
      // Seek video first (should already be at position from slider)
      await _currentController!.seekTo(position);

      // Set audio source with initial position
      final currentNode = _internalNodes[_currentNodeIndex];
      final audioSource = currentNode.isLocalVideo
          ? AudioSource.file(currentNode.videoUrl)
          : AudioSource.uri(Uri.parse(currentNode.videoUrl));
      
      await _audioPlayer.setAudioSource(audioSource, initialPosition: position);
      await _audioPlayer.play();
    } finally {
      if (mounted) {
        setState(() => _isAudioBuffering = false);
      }
    }
  }

  double _getVideoProgress() {
    if (_currentController != null &&
        _currentController!.value.duration > Duration.zero) {
      return _currentController!.value.position.inMilliseconds /
             _currentController!.value.duration.inMilliseconds;
    }
    return 0.0;
  }

  /// NEW: Pause the video and related audio.
  void _pauseVideo() {
    if (_currentController != null && _currentController!.value.isPlaying) {
      _currentController!.pause();
      _audioPlayer.pause();
    }
  }

  /// NEW: Play the video and related audio.
  void _playVideo() {
    if (_currentController != null && !_currentController!.value.isPlaying) {
      _currentController!.play();
      _audioPlayer.play();
    }
  }

  @override
  void didUpdateWidget(covariant InteractiveVisionStoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Pause or play video if isActive state changes
    if (oldWidget.isActive != widget.isActive) {
      if (!widget.isActive) {
        _pauseVideo();
      } else {
        _playVideo();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Get current node regardless of isEnded status
    final currentNodeIndex = _currentNodeIndex < _internalNodes.length ? _currentNodeIndex : 0;
    final currentNode = _internalNodes[currentNodeIndex];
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
            GestureDetector(
              onTap: _isEnded ? null : _togglePlayPause,
              child: IndexedStack(
                index: _activePlayerIndex,
                children: [
                  _buildVideoPlayer(_oldController),
                  _buildVideoPlayer(_currentController),
                ],
              ),
            ),

            // End overlay if the story has ended
            if (_isEnded)
              Container(
                color: Colors.black.withOpacity(0.85),
                width: double.infinity,
                height: double.infinity,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      color: Colors.white,
                      size: 70,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Interactive Vision Ended',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontFamily: 'GilroySemiBold',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'You have reached the end of the interactive vision.',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.white70,
                        fontFamily: 'GilroyMedium',
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 110,
                          height: 110,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: _restartStory,
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.refresh,
                                    color: Colors.white,
                                    size: 36,
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Restart',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontFamily: 'GilroyMedium',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

            // Vision Action Buttons (hide if ended)
            if (!_isEnded)
              Positioned(
                right: 16,
                left: 16,
                top: MediaQuery.of(context).size.height * 0.15,
                child: VisionActionButtons(
                  vision: dummyVision,
                  isTesting: widget.isTesting,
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
                  onPauseVideo: _pauseVideo,
                ),
              ),

            // If we have branching choices showing and the page is active:
            if (_showChoices && !_isTransitioning && widget.isActive && !_isEnded && currentNode.options.length > 1)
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

            // Back button (hide if ended)
            if (!_isEnded)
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
            
            // Overlay pause icon when video is paused and not ended
            if (_currentController != null && !_currentController!.value.isPlaying && !_isEnded)
              Center(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(16),
                  child: const Icon(
                    Icons.pause,
                    color: Colors.white,
                    size: 50,
                  ),
                ),
              ),
            
            // Small progress indicator at the bottom (hide if ended)
            if (_currentController != null && !_isEnded)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  height: 3,
                  child: LinearProgressIndicator(
                    value: _getVideoProgress(),
                    backgroundColor: Colors.grey.withOpacity(0.3),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoPlayer(dynamic controller) {
    if (controller == null || !controller.value.isInitialized) {
      return const SizedBox.expand();
    }

    return SizedBox.expand(
      child: _vrMediaFormat() == vr_player.MediaFormat.STANDARD
        ? StandardVideoPlayer(
            controller: controller,
            onError: (error) {
              debugPrint('Standard video player error: $error');
            },
          )
        : VRVideoPlayer(
            controller: controller,
            mediaFormat: _vrMediaFormat(),
            onError: (error) {
              debugPrint('VR video player error: $error');
            },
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
