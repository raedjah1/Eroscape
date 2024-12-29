import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:keyboard_detection/keyboard_detection.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/poll.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/utils/app_state.dart';
import 'package:pov/utils/vr_video_player.dart';
import 'package:pov/widgets/bottomsheets/breakreminder_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/share_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/tip_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/visiondescription_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/vrsupported_bottomsheet.dart';
import 'package:pov/widgets/dialogs/poll_results_dialog.dart';
import 'package:pov/widgets/visions/vision_action_buttons.dart';
import 'package:pov/widgets/visions/vision_controls.dart';
import 'package:pov/widgets/visions/vision_description.dart';
import 'package:pov/widgets/visions/vision_error_display.dart';
import 'package:provider/provider.dart';
import 'package:video_player_extra/video_player.dart';

/// A screen that displays and controls the playback of Vision content.
///
/// This screen supports:
/// - VR content playback
/// - Gyroscope-based camera rotation
/// - Swipe navigation between multiple visions
/// - Live chat for live visions
/// - Video controls and progress tracking
/// - Social interactions (likes, comments, shares)
class WatchVisionScreen extends StatefulWidget {
  final List<Vision>? visions;
  final Vision? singleVision;
  final bool enableRecommendations;
  final bool enableChat;

  const WatchVisionScreen({
    super.key,
    this.visions,
    this.singleVision,
    this.enableRecommendations = true,
    this.enableChat = false,
  });

  @override
  _WatchVisionScreenState createState() => _WatchVisionScreenState();
}

class _WatchVisionScreenState extends State<WatchVisionScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  // Controllers and state
  final Map<int, VideoPlayerController> _controllers = {};
  late final PageController _pageController;
  late List<Vision> _visionList;
  int _currentIndex = 0;
  bool _controlsVisible = true;
  KeyboardState keyboardState = KeyboardState.hidden;

  // Error tracking
  final Map<int, bool> _hasVideoError = {};
  final Map<int, String?> _errorMessages = {};

  // View counting
  final Map<int, bool> _viewsCounted = {};
  final Map<int, Timer?> _viewTimers = {};

  // Timers
  Timer? _inactivityTimer;
  Timer? _watchTimer;
  int _watchingHours = 0;

  // Constants
  static const int _maxLoadedVideos = 1;
  static const Duration _viewCountThreshold = Duration(seconds: 30);
  static const Duration _controlsFadeDuration = Duration(seconds: 3);
  static const Duration _controlsVisibleDuration = Duration(seconds: 8);

  // Add fade animation controller
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // Add error handling state
  String? _initError;

  @override
  void initState() {
    super.initState();
    _initializeFadeAnimation();
    _initializeBasics();
  }

  void _initializeBasics() {
    try {
      WidgetsBinding.instance.addObserver(this);
      AppState.isHighlightsActive.addListener(_handleHighlightsActive);

      _initializeVisionList();
      _pageController = PageController();

      // Initialize videos
      _initializeVideoPlayer(_currentIndex);
      if (_visionList.length > 1) {
        _initializeVideoPlayer(_currentIndex + 1);
      }

      _startInactivityTimer();
      _startWatchTimer();
    } catch (e) {
      debugPrint('Error initializing screen: $e');
      _initError = 'Failed to initialize the screen. Please try again.';
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initError != null) {
      _showErrorSnackBar(_initError!);
      _initError = null;
    }
  }

  void _initializeVisionList() {
    if (widget.singleVision != null) {
      _visionList = [widget.singleVision!];
    } else if (widget.visions != null && widget.visions!.isNotEmpty) {
      _visionList = List.from(widget.visions!);
    } else {
      _visionList = [];
      throw Exception('No visions available to play.');
    }
  }

  Future<void> _initializeVideoPlayer(int index) async {
    if (index >= _visionList.length) return;
    
    // Check if controller already exists and is healthy
    if (_controllers.containsKey(index)) {
      final existingController = _controllers[index];
      if (existingController != null && existingController.value.isInitialized) {
        return;
      } else {
        // Dispose unhealthy controller
        await existingController?.dispose();
        _controllers.remove(index);
      }
    }

    try {
      final vision = _visionList[index];
      final controller = VideoPlayerController.network(
        vision.url,
        videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: true,
          mediaFormat: MediaFormat.STANDARD,
        ),
      );

      await controller.initialize();
      
      if (!mounted) {
        controller.dispose();
        return;
      }

      setState(() {
        _controllers[index] = controller;
        _tryEnableVRFormat(vision, index);
        
        if (index == _currentIndex) {
          controller.play();
          _handleViewCount(index);
        }
      });
    } catch (e) {
      debugPrint('Error initializing video at index $index: $e');
      if (!mounted) return;
      
      setState(() {
        _hasVideoError[index] = true;
        _errorMessages[index] = 'Unable to play this video. Please check your internet connection and try again.';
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
      debugPrint('VR format not supported: $e');
      _controllers[index]?.setMediaFormat(MediaFormat.STANDARD);
    }
  }

  int _getMediaFormat(String aspectRatio, String stereoMapping) {
    if (aspectRatio == 'VR180') {
      return stereoMapping == 'Side By Side' 
          ? MediaFormat.VR3D180_SBS 
          : stereoMapping == 'Top Bottom'
              ? MediaFormat.VR3D180_OU
              : MediaFormat.VR2D180;
    } else if (aspectRatio == 'VR360') {
      return stereoMapping == 'Side By Side'
          ? MediaFormat.VR3D360_SBS
          : stereoMapping == 'Top Bottom'
              ? MediaFormat.VR3D360_OU
              : MediaFormat.VR2D360;
    }
    return MediaFormat.STANDARD;
  }

  void _handleViewCount(int index) {
    if (_viewsCounted[index] == true) return;
    
    final controller = _controllers[index];
    if (controller == null) return;
    
    _viewTimers[index]?.cancel();
    
    final duration = controller.value.duration;
    final viewThreshold = duration < _viewCountThreshold 
        ? (duration.inMilliseconds * 0.8).round() 
        : _viewCountThreshold.inMilliseconds;
        
    _viewTimers[index] = Timer(Duration(milliseconds: viewThreshold), () async {
      if (!mounted) return;
      
      if (controller.value.isPlaying && 
          (_viewsCounted[index] != true) &&
          _currentIndex == index) {
        try {
          final success = await Provider.of<VisionProvider>(context, listen: false)
              .addView(_visionList[index].pk);
              
          if (success) {
            setState(() => _viewsCounted[index] = true);
            debugPrint('View counted for vision ${_visionList[index].pk}');
          }
        } catch (e) {
          debugPrint('Error counting view: $e');
        }
      }
    });
  }

  void _initializeFadeAnimation() {
    _fadeController = AnimationController(
      duration: _controlsFadeDuration,
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    ));
    _fadeController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() => _controlsVisible = false);
      }
    });
  }

  void _startInactivityTimer() {
    _inactivityTimer?.cancel();
    _fadeController.reset();
    _fadeController.stop();
    
    setState(() => _controlsVisible = true);
    
    _inactivityTimer = Timer(_controlsVisibleDuration, () {
      if (mounted) {
        _fadeController.forward();
      }
    });
  }

  void _startWatchTimer() {
    _watchTimer = Timer.periodic(const Duration(hours: 1), (timer) {
      if (mounted) {
        setState(() => _watchingHours++);
        if (_watchingHours % 2 == 0) {
          _showBreakReminder();
        }
      }
    });
  }

  void _showBreakReminder() {
    showModalBottomSheet(
      context: context,
      builder: (context) => BreakReminderBottomSheet(
        watchingHours: _watchingHours,
        onDisableReminder: () {
          // TODO: Implement disable reminder logic
          Navigator.pop(context);
        },
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Dismiss',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _cleanupResources();
    super.dispose();
  }

  void _cleanupResources() {
    AppState.isHighlightsActive.removeListener(_handleHighlightsActive);
    _inactivityTimer?.cancel();
    _watchTimer?.cancel();
    
    // Cleanup video controllers
    for (var controller in _controllers.values) {
      controller.dispose();
    }
    _controllers.clear();

    // Cancel view timers
    for (var timer in _viewTimers.values) {
      timer?.cancel();
    }
    _viewTimers.clear();
    _viewsCounted.clear();
    _hasVideoError.clear();
    _errorMessages.clear();

    // Reset orientation
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }

  void _handleHighlightsActive() {
    if (!AppState.isHighlightsActive.value) {
      _pauseAllVideos();
    } else {
      _playCurrentVideo();
    }
  }

  void _pauseAllVideos() {
    for (var controller in _controllers.values) {
      if (controller.value.isPlaying) {
        controller.pause();
      }
    }
  }

  void _playCurrentVideo() {
    final controller = _controllers[_currentIndex];
    if (controller != null && !controller.value.isPlaying) {
      controller.play();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || 
        state == AppLifecycleState.inactive) {
      _pauseAllVideos();
    } else if (state == AppLifecycleState.resumed) {
      _playCurrentVideo();
    }
  }

  Future<void> _loadMoreRecommendations() async {
    if (!widget.enableRecommendations || 
        _currentIndex < _visionList.length - 1) return;

    try {
      final visionProvider = Provider.of<VisionProvider>(context, listen: false);
      final nextPage = (_visionList.length ~/ 10) + 1;
      
      final newVisions = await visionProvider.getRecommendedVisions(page: nextPage);
      if (!mounted) return;

      final existingIds = _visionList.map((v) => v.pk).toSet();
      final uniqueNewVisions = newVisions
          .where((vision) => !existingIds.contains(vision.pk))
          .toList();

      if (uniqueNewVisions.isNotEmpty) {
        setState(() {
          _visionList.addAll(uniqueNewVisions);
        });
        _initializeVideoPlayer(_visionList.length - 1);
      }
    } catch (e) {
      debugPrint('Error loading recommendations: $e');
      _showErrorSnackBar('Failed to load more visions.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return OrientationBuilder(
      builder: (context, orientation) {
        return KeyboardDetection(
          controller: KeyboardDetectionController(
            onChanged: (value) => setState(() => keyboardState = value),
          ),
          child: Scaffold(
            body: _buildPageView(),
          ),
        );
      },
    );
  }

  Widget _buildPageView() {
    return GestureDetector(
      onTap: () {
        setState(() => _controlsVisible = true);
        _startInactivityTimer();
      },
      child: PageView.builder(
        scrollDirection: Axis.vertical,
        controller: _pageController,
        itemCount: _visionList.length,
        onPageChanged: _onPageChanged,
        itemBuilder: (context, index) => _buildVisionPage(index),
      ),
    );
  }

  Widget _buildVisionPage(int index) {
    final vision = _visionList[index];
    final controller = _controllers[index];

    return GestureDetector(
      onTap: () {
        if (controller != null) {
          if (_controlsVisible) {
            // Toggle play/pause only if controls are visible
            if (controller.value.isPlaying) {
              controller.pause();
            } else {
              controller.play();
            }
          } else {
            // Just show controls if they're hidden
            _startInactivityTimer();
          }
        }
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_hasVideoError[index] == true)
            VisionErrorDisplay(
              errorMessage: _errorMessages[index],
              onRetry: () {
                setState(() {
                  _hasVideoError[index] = false;
                  _errorMessages[index] = null;
                });
                _initializeVideoPlayer(index);
              },
            )
          else if (controller != null && controller.value.isInitialized)
            VRVideoPlayer(
              controller: controller,
              mediaFormat: MediaFormat.STANDARD,
              onError: (error) {
                setState(() {
                  _hasVideoError[index] = true;
                  _errorMessages[index] = error.toString();
                });
              },
            ),

          if (_controlsVisible)
            FadeTransition(
              opacity: _fadeAnimation,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Top controls
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 16,
                    left: 16,
                    right: 16,
                    child: _buildTopBar(vision),
                  ),

                  // Right action buttons
                  Positioned(
                    right: 16,
                    top: MediaQuery.of(context).size.height * 0.15,
                    child: VisionActionButtons(
                      vision: vision,
                      onInfoPressed: () => _showVisionDescriptionBottomSheet(vision),
                      onSharePressed: _showShareBottomSheet,
                      onPollPressed: _showPollResultsDialog,
                      onVRPressed: () => _showVRSupportedBottomSheet(),
                    ),
                  ),

                  // Video controls
                  if (controller != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: MediaQuery.of(context).size.height * 0.15,
                      child: VisionControls(
                        controller: controller,
                        onClose: () => Navigator.pop(context),
                        isLive: vision.live,
                        onPlayPause: () {
                          setState(() {
                            if (controller.value.isPlaying) {
                              controller.pause();
                            } else {
                              controller.play();
                            }
                          });
                        },
                      ),
                    ),

                  // Description
                  Positioned(
                    left: 16,
                    right: 48,
                    bottom: 32,
                    child: VisionDescription(
                      vision: vision,
                      onTap: () => _showVisionDescriptionBottomSheet(vision),
                    ),
                  ),

                  // Chat input (if enabled and live)
                  if (widget.enableChat && vision.live)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: _buildLiveChatTextField(),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTopBar(Vision vision) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            CircleAvatar(
              backgroundImage: vision.creator?.profilePicUrl != null
                  ? NetworkImage(vision.creator!.profilePicUrl!)
                  : null,
              child: vision.creator?.profilePicUrl == null
                  ? Text(vision.creator!.username!.substring(0, 1).toUpperCase())
                  : null,
            ),
            const SizedBox(width: 8),
            Text(
              '@${vision.creator?.username ?? 'unknown'}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (vision.live)
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }

  Widget _buildLiveChatTextField() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Type to chat...',
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                border: InputBorder.none,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.attach_money, color: Colors.white),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (context) => TipBottomSheet(
                  onSendTip: (message, amount) {
                    // TODO: Implement tip functionality
                    Navigator.pop(context);
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _onPageChanged(int index) {
    _viewTimers[_currentIndex]?.cancel();
    _pauseAllVideos();

    // Calculate real index after list modifications
    final realIndex = index;
    final previousIndex = _currentIndex;
    final isScrollingBack = realIndex < previousIndex;

    setState(() {
      _currentIndex = realIndex;
      _hasVideoError[realIndex] = false;
      _errorMessages[realIndex] = null;
    });

    // Handle cleanup based on scroll direction
    if (!isScrollingBack && realIndex > 1) {
      // Only cleanup when scrolling forward
      final cutoff = realIndex - 1;
      for (var i = 0; i < cutoff; i++) {
        _cleanupControllerAtIndex(i);
        _viewTimers[i]?.cancel();
        _viewTimers.remove(i);
        _viewsCounted.remove(i);
        _hasVideoError.remove(i);
        _errorMessages.remove(i);
      }
      // Remove old visions from list
      if (_visionList.length > cutoff) {
        _visionList.removeRange(0, cutoff);
        // Adjust page controller offset after removing items
        _pageController.jumpToPage(0);
      }
    }

    // Initialize or play current video
    if (!_controllers.containsKey(realIndex)) {
      _initializeVideoPlayer(realIndex);
    } else {
      final controller = _controllers[realIndex];
      if (controller != null) {
        controller.seekTo(Duration.zero);
        controller.play();
        _handleViewCount(realIndex);
      }
    }

    // Preload adjacent videos based on scroll direction
    if (isScrollingBack) {
      // Preload previous video when scrolling back
      final prevIndex = realIndex - 1;
      if (prevIndex >= 0 && !_controllers.containsKey(prevIndex)) {
        _initializeVideoPlayer(prevIndex);
      }
    } else {
      // Preload next video when scrolling forward
      final nextIndex = realIndex + 1;
      if (nextIndex < _visionList.length && !_controllers.containsKey(nextIndex)) {
        _initializeVideoPlayer(nextIndex);
      }
    }

    // Cleanup distant controllers
    _cleanupDistantControllers(realIndex);

    // Load more recommendations if needed
    if (!isScrollingBack && realIndex >= _visionList.length - 2) {
      _loadMoreRecommendations();
    }
  }

  void _cleanupControllerAtIndex(int index) {
    final controller = _controllers[index];
    if (controller != null) {
      if (controller.value.isPlaying) {
        controller.pause();
      }
      controller.dispose();
      _controllers.remove(index);
    }
  }

  void _cleanupDistantControllers(int currentIndex) {
    final indicesToCleanup = _controllers.keys
        .where((index) => (index - currentIndex).abs() > _maxLoadedVideos)
        .toList();

    for (var index in indicesToCleanup) {
      _cleanupControllerAtIndex(index);
    }
  }

  void _showVisionDescriptionBottomSheet(Vision vision) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => VisionDescriptionBottomSheet(
        description: vision.description,
        host: vision.creator!,
        guests: const [],
        onReport: () {
          // TODO: Implement report functionality
          Navigator.pop(context);
        },
      ),
    );
  }

  void _showShareBottomSheet() {
    showModalBottomSheet(
      context: context,
      builder: (context) => ShareBottomSheet(
        onInstagramShare: () {
          // TODO: Implement Instagram sharing
          Navigator.pop(context);
        },
        onTikTokShare: () {
          // TODO: Implement TikTok sharing
          Navigator.pop(context);
        },
        onTwitterShare: () {
          // TODO: Implement Twitter sharing
          Navigator.pop(context);
        },
        onOtherShare: () {
          // TODO: Implement other sharing options
          Navigator.pop(context);
        },
      ),
    );
  }

  void _showPollResultsDialog() {
    showDialog(
      context: context,
      builder: (context) => PollResultsDialog(
        poll: Poll(
          pk: 1,
          question: "Sample Question",
          totalVotes: 100,
          items: [
            PollItem(text: "Option 1", percentage: 30, selected: false, votes: 30),
            PollItem(text: "Option 2", percentage: 70, selected: true, votes: 70),
          ],
        ),
        timeRemaining: "1:30",
        onClose: () => Navigator.pop(context),
      ),
    );
  }

  void _showVRSupportedBottomSheet() {
    showModalBottomSheet(
      context: context,
      builder: (context) => VRSupportedBottomSheet(
        onConnectVR: () {
          // TODO: Implement VR connection
          Navigator.pop(context);
        },
        onView180360: () {
          // TODO: Implement 180/360 view
          Navigator.pop(context);
        },
      ),
    );
  }
}


