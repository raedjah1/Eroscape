import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:keyboard_detection/keyboard_detection.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/utils/app_state.dart'; // Ensure this import exists
import 'package:pov/utils/vr_video_player.dart';
import 'package:pov/widgets/bottomsheets/visiondescription_bottomsheet.dart';
import 'package:pov/widgets/buttons/SquaredIconTextButton.dart';
import 'package:pov/widgets/creator/CreatorWidget.dart';
import 'package:video_player_extra/video_player.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/models/poll.dart';
import 'package:pov/widgets/bottomsheets/breakreminder_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/share_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/tip_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/vrsupported_bottomsheet.dart';
import 'package:pov/widgets/dialogs/poll_results_dialog.dart';
/// A screen that displays and controls the playback of Vision content.
///
/// This screen supports VR content, gyroscope-based camera rotation,
/// and swipe navigation between multiple visions.
class WatchVisionScreen extends StatefulWidget {
  final List<Vision>? visions;
  final Vision? singleVision;
  final bool enableRecommendations;
  final bool enableChat; // Add this parameter

  const WatchVisionScreen({
    super.key,
    this.visions,
    this.singleVision,
    this.enableRecommendations = true,
    this.enableChat = false, // Default to false
  });

  @override
  _WatchVisionScreenState createState() => _WatchVisionScreenState();
}

class _WatchVisionScreenState extends State<WatchVisionScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final Map<int, VideoPlayerController> _controllers = {};
  late final PageController _pageController;
  late List<Vision> _visionList;
  int _currentIndex = 0;
  final bool _isSwipingPage = false;
  bool _controlsVisible = true;
  Timer? _inactivityTimer;
  int _watchingHours = 0;
  Timer? _watchTimer;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  KeyboardState keyboardState = KeyboardState.hidden;
  final Map<int, bool> _hasVideoError = {};
  final Map<int, String?> _errorMessages = {};

  // Define the maximum number of videos to keep loaded
  static const int _maxLoadedVideos = 3;

  // Add these new properties
  final Map<int, bool> _viewsCounted = {};
  final Map<int, Timer?> _viewTimers = {};

  /// Listener callback for highlights tab changes
  void _handleHighlightsActive() {
    if (!AppState.isHighlightsActive.value) {
      pauseAllVideos();
    } else {
      playCurrentVideo(); // Resume video when Highlights tab becomes active
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Listen to the highlights tab active state
    AppState.isHighlightsActive.addListener(_handleHighlightsActive);

    _initializeVisionList();
    _initializePageController();

    // Initialize the current and next video
    _initializeVideoPlayer(_currentIndex);
    if (_visionList.length > 1) {
      _initializeVideoPlayer(_currentIndex + 1);
    }

    _startInactivityTimer();
    _startWatchTimer();
    _initializeFadeAnimation();
  }

  void _initializeVisionList() {
    if (widget.singleVision != null) {
      _visionList = [widget.singleVision!];
    } else if (widget.visions != null && widget.visions!.isNotEmpty) {
      _visionList = List.from(widget.visions!);
    } else {
      // Load initial recommendations or show an error
      _visionList = []; // Replace with actual recommendation logic
    }
  }

  void _initializePageController() {
    _pageController = PageController(initialPage: 0);
  }

  void _initializeVideoPlayer(int index) {
    if (_visionList.isEmpty) {
      setState(() {
        _hasVideoError[index] = true;
        _errorMessages[index] = 'No vision available to play.';
      });
      return;
    }

    try {
      final newController = VideoPlayerController.network(
        _visionList[index].url,
        videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: true,
          mediaFormat: MediaFormat.STANDARD,
        ),
      );

      newController.initialize().then((_) {
        if (!mounted) return;
        
        setState(() {
          _controllers[index] = newController;
          _tryEnableVRFormat(_visionList[index], index);
          if (index == _currentIndex) {
            _controllers[index]?.play();
            // Start view counting when video starts playing
            _handleViewCount(index);
          }
        });
      }).catchError((error) {
        print('Error initializing video: $error');
        if (!mounted) return;
        
        setState(() {
          _hasVideoError[index] = true;
          _errorMessages[index] = 'Unable to play this video.';
        });
      });
    } catch (e) {
      print('Exception during video initialization: $e');
      if (!mounted) return;
      
      setState(() {
        _hasVideoError[index] = true;
        _errorMessages[index] = 'Video playback error occurred.';
      });
    }
  }

  void _tryEnableVRFormat(Vision vision, int index) {
    try {
      if (vision.aspectRatio == 'VR180' || vision.aspectRatio == 'VR360') {
        int format = _getMediaFormat(vision.aspectRatio ?? '', vision.stereoMapping ?? '');
        _controllers[index]?.setMediaFormat(format);
      }
    } catch (e) {
      print('VR format not supported: $e');
      // Fallback to standard format
      _controllers[index]?.setMediaFormat(MediaFormat.STANDARD);
    }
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

  void _startInactivityTimer() {
    _inactivityTimer?.cancel();
    _inactivityTimer = Timer(const Duration(seconds: 5), () {
      setState(() {
        _controlsVisible = false;
      });
    });
  }

  void _startWatchTimer() {
    _watchTimer = Timer.periodic(const Duration(hours: 1), (timer) {
      setState(() {
        _watchingHours++;
      });
      if (_watchingHours % 2 == 0) {
        _showBreakReminder();
      }
    });
  }

  void _initializeFadeAnimation() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );
    _fadeAnimation =
        Tween<double>(begin: 0.0, end: 1.0).animate(_fadeController);
    _fadeController.forward();
  }

  void _showControls() {
    setState(() {
      _controlsVisible = true;
    });
    _fadeController.forward();
    _startFadeOutTimer();
  }

  void _startFadeOutTimer() {
    Timer(const Duration(seconds: 2), () {
      if (mounted) {
        _fadeController.reverse();
      }
    });
  }

  @override
  void dispose() {
    // Remove listener
    AppState.isHighlightsActive.removeListener(_handleHighlightsActive);

    // Cancel timers first
    _inactivityTimer?.cancel();
    _watchTimer?.cancel();
    _fadeController.dispose();

    // Pause all videos
    _controllers.forEach((_, controller) {
      if (controller.value.isPlaying) {
        controller.pause();
      }
    });

    _controllers.forEach((index, controller) {
      controller.dispose();
    });

    _controllers.clear();

    // Reset system orientation
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);

    // Cancel all view timers
    _viewTimers.forEach((index, timer) {
      timer?.cancel();
    });

    super.dispose();
  }

  void pauseAllVideos() {
    _controllers.forEach((_, controller) {
      if (controller.value.isPlaying) {
        controller.pause();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      pauseAllVideos();
    } else if (state == AppLifecycleState.resumed) {
      if (_controllers.containsKey(_currentIndex)) {
        _controllers[_currentIndex]?.play();
      }
    }
  }

  void _onPageChanged(int index) {
    if (!mounted) return;

    // Cancel view timer for previous video
    _viewTimers[_currentIndex]?.cancel();

    // Pause all currently playing videos except the new one
    _controllers.forEach((idx, controller) {
      if (idx != index && controller.value.isPlaying) {
        controller.pause();
        print('Paused controller for video at index $idx');
      }
    });

    setState(() {
      _currentIndex = index;
      _hasVideoError[index] = false;
      _errorMessages[index] = null;
    });

    // Initialize controller for current page if it doesn't exist
    if (!_controllers.containsKey(index)) {
      print('Initializing video player for index $index');
      _initializeVideoPlayer(index);
    } else {
      // Ensure the video starts from the beginning
      _controllers[index]?.seekTo(Duration.zero);
      _controllers[index]?.play();
      print('Playing existing video at index $index');
      
      // Start view counting for the new video
      _handleViewCount(index);
    }

    // Preload adjacent videos within the maxLoadedVideos range
    for (var i = -1; i <= 1; i++) {
      final targetIndex = index + i;
      if (targetIndex >= 0 && 
          targetIndex < _visionList.length && 
          !_controllers.containsKey(targetIndex)) {
        print('Preloading video at index $targetIndex');
        _initializeVideoPlayer(targetIndex);
      }
    }

    // Cleanup distant controllers
    _cleanupDistantControllers(index);

    // Add this check
    if (index >= _visionList.length - 2) { // Load more when 2 items from end
      _loadMoreRecommendations();
    }
  }

  void _cleanupDistantControllers(int currentIndex) {
    // Get list of indices to cleanup
    final indicesToCleanup = _controllers.keys.where((index) =>
        (index - currentIndex).abs() >= _maxLoadedVideos).toList();

    // Cleanup controllers that are too far away
    for (var index in indicesToCleanup) {
      final controller = _controllers[index];
      if (controller != null) {
        if (controller.value.isPlaying) {
          controller.pause();
          print('Paused controller for video at index $index');
        }
        
        // Remove from controllers map before disposing
        _controllers.remove(index);
        print('Removing controller for index $index from controllers map');
        
        Future.delayed(const Duration(seconds: 2), () {
          print('Disposing controller for index $index');
          controller.dispose();
        });
      }
    }
  }

  void _checkVRSupport(Vision vision) {
    if (vision.aspectRatio == 'VR180' || vision.aspectRatio == 'VR360') {
      showModalBottomSheet(
        context: context,
        builder: (BuildContext context) {
          return VRSupportedBottomSheet(
            onConnectVR: () {
              // Implement VR connection logic
            },
            onView180360: () {
              // Implement 180/360 view logic
            },
          );
        },
      );
    }
  }

  void _showBreakReminder() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return BreakReminderBottomSheet(
          watchingHours: _watchingHours,
          onDisableReminder: () {
            // Implement disable reminder logic
          },
        );
      },
    );
  }

  void _showShareBottomSheet() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return ShareBottomSheet(
          onInstagramShare: () {
            // Implement Instagram sharing
          },
          onTikTokShare: () {
            // Implement TikTok sharing
          },
          onTwitterShare: () {
            // Implement Twitter sharing
          },
          onOtherShare: () {
            // Implement other sharing options
          },
        );
      },
    );
  }

  void _showPollResultsDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return PollResultsDialog(
          poll: Poll(
            pk: 1, // Add a unique identifier for the poll
            question: "Sample Question",
            totalVotes: 100, // Add the total number of votes
            items: [
              PollItem(
                  text: "Option 1", percentage: 30, selected: false, votes: 30),
              PollItem(
                  text: "Option 2", percentage: 70, selected: true, votes: 70),
            ],
          ),
          timeRemaining: "1:30",
          onClose: () {
            Navigator.of(context).pop();
          },
        );
      },
    );
  }

  Future<List<Vision>> fetchRecommendations() async {
    try {
      if (!mounted) return [];
      
      // Get the VisionProvider instance
      final visionProvider = Provider.of<VisionProvider>(context, listen: false);
      
      // Calculate the next page number based on current visions
      final nextPage = (_visionList.length ~/ 10) + 1; // Assuming 10 items per page
      
      // Fetch recommended visions using the provider
      final visions = await visionProvider.getRecommendedVisions(page: nextPage);
      
      // Filter out any visions that are already in the list
      final existingIds = _visionList.map((v) => v.pk).toSet();
      return visions.where((vision) => !existingIds.contains(vision.pk)).toList();
      
    } catch (error) {
      print('Error fetching recommendations: $error');
      return []; // Return empty list on error
    }
  }

  void _loadMoreRecommendations() async {
    if (widget.enableRecommendations &&
        _currentIndex == _visionList.length - 1) {
      
      final newRecommendations = await fetchRecommendations();
      
      if (mounted && newRecommendations.isNotEmpty) {
        setState(() {
          _visionList.addAll(newRecommendations);
        });
        
        // Preload the first new video
        if (newRecommendations.isNotEmpty) {
          _initializeVideoPlayer(_visionList.length - 1);
        }
      }
    }
  }

  // TODO: Implement this
  void _toggleFullScreen() {
    setState(() {
      if (MediaQuery.of(context).orientation == Orientation.portrait) {
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
      } else {
        SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return OrientationBuilder(
      builder: (context, orientation) {
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
          DeviceOrientation.portraitUp,
        ]);
        return KeyboardDetection(
          controller: KeyboardDetectionController(
            onChanged: (value) {
              print('Keyboard visibility onChanged: $value');
              setState(() {
                keyboardState = value;
              });
            },
          ),
          child: Scaffold(
            body: GestureDetector(
              onTap: _showControls,
              child: PageView.builder(
                scrollDirection: Axis.vertical, // Change to vertical scrolling
                controller: _pageController,
                itemCount: _visionList.length,
                onPageChanged: _onPageChanged,
                itemBuilder: (context, index) {
                  return _buildVisionPage(_visionList[index], index);
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildVisionPage(Vision vision, int index) {
    // bool isVRContent = false;
    // bool isVRContent = vision.aspectRatio == 'VR180' || vision.aspectRatio == 'VR360';
    
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_hasVideoError[index] == true)
          _buildErrorDisplay(index)
        else if (_controllers[index] != null && _controllers[index]!.value.isInitialized)
          VRVideoPlayer(
            controller: _controllers[index]!,
            mediaFormat: MediaFormat.STANDARD,
            onError: (error) {
              if (!mounted) return;
              setState(() {
                _hasVideoError[index] = true;
                _errorMessages[index] = error.toString();
              });
            },
          ),
        Positioned(
          top: MediaQuery.of(context).padding.top + 16,
          left: 0,
          right: 0,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: _buildTopControls(vision),
          ),
        ),
        Positioned(
          right: 16,
          bottom: MediaQuery.of(context).size.height * 0.3,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: _buildRightButtons(vision),
          ),
        ),
        // if (isVRContent) ...[
        //   Positioned(
        //     left: 16,
        //     bottom: MediaQuery.of(context).size.height * 0.4,
        //     child: FadeTransition(
        //       opacity: _fadeAnimation,
        //       child: Column(
        //         children: [
        //           Container(
        //             decoration: BoxDecoration(
        //               color: Colors.black.withOpacity(0.5),
        //               shape: BoxShape.circle,
        //             ),
        //             child: IconButton(
        //               icon: const Icon(Icons.keyboard_arrow_up, color: Colors.white, size: 40),
        //               onPressed: () {
        //                 if (_currentIndex > 0) {
        //                   _pageController.previousPage(
        //                     duration: const Duration(milliseconds: 300),
        //                     curve: Curves.easeInOut,
        //                   );
        //                 }
        //               },
        //             ),
        //           ),
        //           const SizedBox(height: 16),
        //           Container(
        //             decoration: BoxDecoration(
        //               color: Colors.black.withOpacity(0.5),
        //               shape: BoxShape.circle,
        //             ),
        //             child: IconButton(
        //               icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 40),
        //               onPressed: () {
        //                 if (_currentIndex < _visionList.length - 1) {
        //                   _pageController.nextPage(
        //                     duration: const Duration(milliseconds: 300),
        //                     curve: Curves.easeInOut,
        //                   );
        //                 }
        //               },
        //             ),
        //           ),
        //         ],
        //       ),
        //     ),
        //   ),
        // ],
        Positioned(
          left: 16,
          right: 48, // Give space for right buttons
          bottom: 100,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: _buildDescriptionSection(vision),
          ),
        ),
        // Only show chat/controls if enableChat is true
        if (widget.enableChat)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: vision.live
                ? _buildOverlayControls(vision, index)
                : _buildLiveChatTextField(),
          ),
      ],
    );
  }

  Widget _buildLiveChatTextField() {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        constraints: const BoxConstraints(
          maxHeight: 120,
          minHeight: 60,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                style: const TextStyle(color: Colors.white),
                maxLines: null,
                minLines: 1,
                decoration: InputDecoration(
                  hintText: 'Type to chat...',
                  hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            Container(
              width: 32,
              height: 32,
              margin: const EdgeInsets.only(left: 8, bottom: 4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Theme.of(context).primaryColor,
              ),
              child: IconButton(
                icon: const Icon(Icons.attach_money, size: 18),
                color: Colors.white,
                padding: EdgeInsets.zero,
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (BuildContext context) {
                      return TipBottomSheet(
                        onSendTip: (message, amount) {
                          // TODO: Implement sending tip functionality
                          print('Tip sent: $message, $amount');
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeftButtons(Vision vision) {
    return Positioned(
      left: 16,
      bottom: 80,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          SquareIconTextButton(
            icon:
                SvgPicture.asset('assets/icons/info.svg', color: Colors.white),
            text: 'Info',
            onPressed: () {
              _showVisionDescriptionBottomSheet(vision);
            },
            size: 60,
          ),
          const SizedBox(height: 16),
          SquareIconTextButton(
            icon:
                SvgPicture.asset('assets/icons/share.svg', color: Colors.white),
            text: 'Share',
            onPressed: () {
              _showShareBottomSheet();
            },
            size: 60,
          ),
        ],
      ),
    );
  }

  Widget _buildRightButtons(Vision vision) {
    return Positioned(
      right: 16,
      bottom: 80,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          SquareIconTextButton(
            icon:
                SvgPicture.asset('assets/icons/poll.svg', color: Colors.white),
            text: 'Poll',
            onPressed: () {
              _showPollResultsDialog();
            },
            size: 60,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 16),
          SquareIconTextButton(
            icon:
                SvgPicture.asset('assets/icons/heart.svg', color: Colors.white),
            text: '${vision.likes}',
            onPressed: () {
              // TODO: Implement like functionality
            },
            size: 60,
          ),
          const SizedBox(height: 16),
          SquareIconTextButton(
            icon: SvgPicture.asset('assets/icons/comment.svg',
                color: Colors.white),
            text: '${vision.likes}',
            onPressed: () {
              // TODO: Implement comment functionality
            },
            size: 60,
          ),
          const SizedBox(height: 16),
          SquareIconTextButton(
            icon: SvgPicture.asset('assets/icons/vr_headset.svg',
                color: Colors.white),
            text: 'VR',
            onPressed: () {
              _showVRSupportedBottomSheet();
            },
            size: 60,
          ),
        ],
      ),
    );
  }

  void _showVisionDescriptionBottomSheet(Vision vision) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return VisionDescriptionBottomSheet(
          description: vision.description,
          host: vision.creator!,
          guests: const [],
          onReport: () {
            // TODO: Implement report functionality
            Navigator.pop(context);
          },
        );
      },
    );
  }

  void _showPollDialog(Vision vision) {}

  void _showVRSupportedBottomSheet() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return VRSupportedBottomSheet(
          onConnectVR: () {
            // TODO: Implement VR connection logic
          },
          onView180360: () {
            // TODO: Implement 180/360 view logic
          },
        );
      },
    );
  }

  Widget _buildTopControls(Vision vision) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                CreatorWidget(
                  creator: vision.creator!,
                  isDetailed: false,
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'LIVE',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverlayControls(Vision vision, int index) {
    return SizedBox(
      height: 192, // Adjust this value to change the height of the control box
      child: Card(
        margin: EdgeInsets.zero,
        color: Colors.black.withOpacity(0.5),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildCenterControls(index),
            _buildProgressBar(index),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterControls(int index) {
    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            icon: const Icon(Icons.replay_10, color: Colors.white, size: 40),
            onPressed: () => _controllers[index]?.seekTo(
                _controllers[index]!.value.position - const Duration(seconds: 10)),
          ),
          IconButton(
            icon: Icon(
                _controllers[index]!.value.isPlaying ? Icons.pause : Icons.play_arrow,
                color: Colors.white,
                size: 60),
            onPressed: () {
              setState(() {
                _controllers[index]!.value.isPlaying
                    ? _controllers[index]!.pause()
                    : _controllers[index]!.play();
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.forward_10, color: Colors.white, size: 40),
            onPressed: () => _controllers[index]?.seekTo(
                _controllers[index]!.value.position + const Duration(seconds: 10)),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar(int index) {
    return ValueListenableBuilder(
      valueListenable: _controllers[index]!,
      builder: (context, VideoPlayerValue value, child) {
        final position = value.position;
        final duration = value.duration;
        return Column(
          children: [
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: Colors.white,
                inactiveTrackColor: Colors.white.withOpacity(0.3),
                thumbColor: Colors.white,
                overlayColor: Colors.white.withOpacity(0.3),
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
              ),
              child: Slider(
                value: position.inMilliseconds.toDouble(),
                min: 0.0,
                max: duration.inMilliseconds.toDouble(),
                onChanged: (newPosition) {
                  _controllers[index]!
                      .seekTo(Duration(milliseconds: newPosition.round()));
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(
                  top: 8, left: 16, right: 16, bottom: 32),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatDuration(position),
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                  Text(
                    _formatDuration(duration),
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return [if (duration.inHours > 0) hours, minutes, seconds].join(':');
  }

  Widget _buildErrorDisplay(int index) {
    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 48),
            const SizedBox(height: 16),
            Text(
              _errorMessages[index] ?? 'Video playback error',
              style: const TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _hasVideoError[index] = false;
                  _errorMessages[index] = null;
                });
                _initializeVideoPlayer(index);
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDescriptionSection(Vision vision) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '@${vision.creator?.username ?? 'unknown'}',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          vision.description,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  void playCurrentVideo() {
    if (_controllers.containsKey(_currentIndex) &&
        !_controllers[_currentIndex]!.value.isPlaying) {
      _controllers[_currentIndex]?.play();
    }
  }

  void _handleViewCount(int index) {
    if (_viewsCounted[index] == true) return;
    
    final controller = _controllers[index];
    if (controller == null) return;
    
    // Cancel any existing timer for this video
    _viewTimers[index]?.cancel();
    
    final duration = controller.value.duration;
    const minViewDuration = Duration(seconds: 30);
    
    // For videos shorter than 30 seconds, use 80% of duration
    final viewThreshold = duration < minViewDuration 
        ? (duration.inMilliseconds * 0.8).round() 
        : minViewDuration.inMilliseconds;
        
    _viewTimers[index] = Timer(Duration(milliseconds: viewThreshold), () async {
      if (!mounted) return;
      
      // Only count the view if the video is still playing and we haven't counted it yet
      if (controller.value.isPlaying && 
          (_viewsCounted[index] != true) &&
          _currentIndex == index) {
        
        final success = await Provider.of<VisionProvider>(context, listen: false)
            .addView(_visionList[index].pk);
            
        if (success) {
          _viewsCounted[index] = true;
          print('View counted for vision ${_visionList[index].pk}');
        }
      }
    });
  }
}

