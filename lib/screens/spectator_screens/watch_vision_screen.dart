import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:keyboard_detection/keyboard_detection.dart';
import 'package:pov/models/poll.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/providers/PaymentsProvider.dart';
import 'package:pov/providers/CommentProvider.dart';
import 'package:pov/screens/spectator_screens/interactive_story_page.dart';
import 'package:pov/utils/app_state.dart';
import 'package:pov/utils/vr_video_player.dart';
import 'package:pov/widgets/bottomsheets/breakreminder_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/report_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/share_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/tip_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/visiondescription_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/vrsupported_bottomsheet.dart';
import 'package:pov/widgets/buttons/SquaredIconTextButton.dart';
import 'package:pov/widgets/chat/chat_overlay.dart';
import 'package:pov/widgets/comments/CommentModal.dart';
import 'package:pov/widgets/dialogs/poll_results_dialog.dart';
import 'package:pov/widgets/visions/vision_action_buttons.dart';
import 'package:pov/widgets/visions/vision_controls.dart';
import 'package:pov/widgets/visions/vision_description.dart';
import 'package:pov/widgets/visions/vision_error_display.dart';
import 'package:pov/widgets/visions/ShimmerHighlightScreen.dart';
import 'package:provider/provider.dart';
import 'package:video_player_extra/video_player_extra.dart' as vr_player;
import 'package:video_player/video_player.dart' as standard_player;
import 'package:pov/widgets/chat/chat_modal.dart';
import 'package:pov/widgets/tips/tip_notification.dart';
import 'package:pov/models/chat_message.dart';
import 'package:pov/services/live_chat_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:collection';
import 'package:pov/utils/standard_video_player.dart';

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
  final bool showControls;
  final bool showCloseButton;
  final bool isActive;
  final bool isTesting;
  final String? authToken;

  const WatchVisionScreen({
    Key? key,
    this.visions,
    this.singleVision,
    this.enableRecommendations = true,
    this.enableChat = true,
    this.showControls = true,
    this.showCloseButton = true,
    this.isActive = true,
    this.isTesting = false,
    this.authToken,
  }) : super(key: key);

  @override
  _WatchVisionScreenState createState() => _WatchVisionScreenState();
}

class _WatchVisionScreenState extends State<WatchVisionScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  // Separate controllers for standard and VR videos
  final Map<int, standard_player.VideoPlayerController> _standardControllers = {};
  final Map<int, vr_player.VideoPlayerController> _vrControllers = {};
  final Set<int> _standardVideoIndices = {};
  final PageController _pageController = PageController();
  final Map<int, GlobalKey> _standardPlayerKeys = {};
  final Map<int, GlobalKey<VRVideoPlayerState>> _vrPlayerKeys = {};
  List<Vision> _visionList = [];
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

  // Add tip state
  ChatMessage? _currentTipMessage;
  StreamSubscription<List<ChatMessage>>? _tipSubscription;
  Timer? _tipDismissTimer;
  LiveChatService? _chatService;
  final Queue<ChatMessage> _tipQueue = Queue<ChatMessage>();
  bool _isShowingTip = false;

  // Add viewer count state
  int _viewerCount = 0;
  StreamSubscription<int>? _viewerCountSubscription;

  // Add fullscreen state
  bool _isFullscreen = false;

  // Add chat overlay state
  bool _isChatOverlayVisible = false;

  @override
  void initState() {
    super.initState();
    // Initialize vision list first
    _initializeVisionList();
    // Initialize player key for current index
    _standardPlayerKeys[_currentIndex] = GlobalKey();
    _vrPlayerKeys[_currentIndex] = GlobalKey<VRVideoPlayerState>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeFadeAnimation();
      _initializeBasics();
      _initializeTipListener();
    });
  }

  @override
  void didUpdateWidget(WatchVisionScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    // Handle active state changes
    if (oldWidget.isActive != widget.isActive) {
      if (!widget.isActive) {
        _pauseAllVideos();
        _cleanupInactiveControllers();
      } else {
        _initializeVideoPlayer(_currentIndex);
      }
    }
  }

  void _initializeBasics() {
    try {
      WidgetsBinding.instance.addObserver(this);
      AppState.isHighlightsActive.addListener(_handleHighlightsActive);

      // Initialize videos
      _initializeVideoPlayer(_currentIndex);
      if (_visionList.length > 1) {
        _initializeVideoPlayer(_currentIndex + 1);
      }

      _startInactivityTimer();
      _startWatchTimer();
      
      // Initialize viewer count for live vision
      if (_visionList[_currentIndex].live) {
        _initializeViewerCount(_visionList[_currentIndex]);
      }
    } catch (e) {
      debugPrint('Error initializing screen: $e');
      _initError = 'Failed to initialize the screen. Please try again.';
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_initError != null) {
        _showErrorSnackBar(_initError!);
        _initError = null;
      }
    });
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

    // Skip initialization for interactive visions
    if (_visionList[index].isInteractive &&
        _visionList[index].storyNodes != null &&
        _visionList[index].storyNodes!.isNotEmpty) {
      return;
    }

    // Check if a controller already exists and is initialized
    if (_standardControllers.containsKey(index) && _standardControllers[index]?.value.isInitialized == true) {
      return;
    }
    if (_vrControllers.containsKey(index) && _vrControllers[index]?.value.isInitialized == true) {
      return;
    }

    // Cleanup any existing controller first
    await _cleanupControllerAtIndex(index);

    try {
      final vision = _visionList[index];
      debugPrint('Initializing video at index $index: ${vision.url}');

      await Future.delayed(const Duration(milliseconds: 100));

      final mediaFormat = _getMediaFormat(
        vision.aspectRatio ?? '',
        vision.stereoMapping ?? ''
      );

      final isStandardVideo = mediaFormat == vr_player.MediaFormat.STANDARD;
      
      // Handle Google Drive URLs
      String videoUrl = vision.url;
      Map<String, String> headers = {};
      
      if (vision.url.contains('www.googleapis.com/drive') && widget.authToken != null) {
        videoUrl = vision.url;
        if (!videoUrl.contains('alt=media')) {
          videoUrl = '${videoUrl}alt=media';
        }
        if (!videoUrl.contains('key=')) {
          videoUrl = '${videoUrl}&key=AIzaSyArcdNRJYUBwwL30WqdX1JmiK7oNOWF4pQ';
        }
        if (!videoUrl.contains('quality=')) {
          videoUrl = '$videoUrl&quality=hd1080';
        }
        headers = {
          'Authorization': 'Bearer ${widget.authToken}',
        };
      }

      if (isStandardVideo) {
        // Check again before creating new controller
        if (_standardControllers.containsKey(index)) return;

        final controller = standard_player.VideoPlayerController.network(
          videoUrl,
          httpHeaders: headers,
        );
        
        controller.addListener(() {
          if (controller.value.hasError) {
            debugPrint('Video player error: ${controller.value.errorDescription}');
            if (mounted) {
              setState(() {
                _hasVideoError[index] = true;
                _errorMessages[index] = controller.value.errorDescription ?? 'Video playback error occurred';
              });
            }
          }
        });

        try {
          await controller.initialize().timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              if (mounted) {
                setState(() {
                  _hasVideoError[index] = true;
                  _errorMessages[index] = 'Video initialization timed out';
                });
              }
              throw TimeoutException('Video initialization timed out');
            },
          );

          if (!mounted) {
            await controller.dispose();
            return;
          }

          setState(() {
            _standardControllers[index] = controller;
            _standardVideoIndices.add(index);
            _hasVideoError[index] = false;
            _errorMessages[index] = null;

            if (index == _currentIndex && widget.isActive) {
              controller.play();
              _handleViewCount(index);
            }
          });

          _addVideoStateListeners(index);
        } catch (e) {
          debugPrint('Error initializing standard video: $e');
          await controller.dispose();
          if (mounted) {
            setState(() {
              _hasVideoError[index] = true;
              _errorMessages[index] = 'Failed to load video: ${e.toString()}';
            });
          }
          rethrow;
        }
      } else {
        // Check again before creating new controller
        if (_vrControllers.containsKey(index)) return;

        final controller = vr_player.VideoPlayerController.network(
          videoUrl,
          httpHeaders: headers,
          videoPlayerOptions: vr_player.VideoPlayerOptions(
            mixWithOthers: true,
            mediaFormat: mediaFormat,
          ),
        );

        controller.addListener(() {
          if (controller.value.hasError && mounted) {
            setState(() {
              _hasVideoError[index] = true;
              _errorMessages[index] = controller.value.errorDescription ?? 'Video playback error occurred';
            });
          }
        });

        try {
          await controller.initialize().timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              if (mounted) {
                setState(() {
                  _hasVideoError[index] = true;
                  _errorMessages[index] = 'Video initialization timed out';
                });
              }
              throw TimeoutException('Video initialization timed out');
            },
          );

          if (!mounted) {
            await controller.dispose();
            return;
          }

          setState(() {
            _vrControllers[index] = controller;
            _hasVideoError[index] = false;
            _errorMessages[index] = null;

            if (index == _currentIndex && widget.isActive) {
              controller.play();
              _handleViewCount(index);
            }
          });

          _addVideoStateListeners(index);
        } catch (e) {
          debugPrint('Error initializing VR video: $e');
          await controller.dispose();
          if (mounted) {
            setState(() {
              _hasVideoError[index] = true;
              _errorMessages[index] = 'Failed to load video: ${e.toString()}';
            });
          }
          rethrow;
        }
      }
    } catch (e, stack) {
      debugPrint('Error initializing video at index $index: $e\n$stack');
      if (!mounted) return;

      setState(() {
        _hasVideoError[index] = true;
        _errorMessages[index] = 'Unable to play this video. Please try again.';
      });
    }
  }

  Future<void> _cleanupControllerAtIndex(int index) async {
    try {
      // Cancel any existing view timer first
      _viewTimers[index]?.cancel();
      _viewTimers.remove(index);

      // Cleanup standard controller
      if (_standardControllers.containsKey(index)) {
        final controller = _standardControllers[index];
        if (controller != null) {
          await controller.pause();
          controller.removeListener(() {});
          await controller.dispose();
          if (mounted) {
            setState(() {
              _standardControllers.remove(index);
              _standardVideoIndices.remove(index);
              if (index != _currentIndex) {
                _standardPlayerKeys.remove(index);
              }
            });
          }
        }
      }

      // Cleanup VR controller
      if (_vrControllers.containsKey(index)) {
        final controller = _vrControllers[index];
        if (controller != null) {
          await controller.pause();
          controller.removeListener(() {});
          await controller.dispose();
          if (mounted) {
            setState(() {
              _vrControllers.remove(index);
              if (index != _currentIndex) {
                _vrPlayerKeys.remove(index);
              }
            });
          }
        }
      }

      // Clear error states
      if (mounted) {
        setState(() {
          _hasVideoError.remove(index);
          _errorMessages.remove(index);
          _viewsCounted.remove(index);
        });
      }
    } catch (e) {
      debugPrint('Error cleaning up controller at index $index: $e');
    }
  }

  int _getMediaFormat(String aspectRatio, String stereoMapping) {
    if (aspectRatio == 'VR180') {
      return stereoMapping == 'sidebyside'
          ? vr_player.MediaFormat.VR3D180_SBS
          : stereoMapping == 'topbottom'
              ? vr_player.MediaFormat.VR3D180_OU
              : vr_player.MediaFormat.VR2D180;
    } else if (aspectRatio == 'VR360') {
      return stereoMapping == 'sidebyside'
          ? vr_player.MediaFormat.VR3D360_SBS
          : stereoMapping == 'topbottom'
              ? vr_player.MediaFormat.VR3D360_OU
              : vr_player.MediaFormat.VR2D360;
    }
    return vr_player.MediaFormat.STANDARD;
  }

  void _handleViewCount(int index) {
    if (_viewsCounted[index] == true) return;

    Duration? duration;
    bool isPlaying = false;

    if (_standardVideoIndices.contains(index)) {
      final controller = _standardControllers[index];
      if (controller != null) {
        duration = (controller).value.duration;
        isPlaying = (controller).value.isPlaying;
      }
    } else {
      final controller = _vrControllers[index];
      if (controller != null) {
        duration = (controller).value.duration;
        isPlaying = (controller).value.isPlaying;
      }
    }

    if (duration == null) return;

    _viewTimers[index]?.cancel();

    final viewThreshold = duration < _viewCountThreshold
        ? (duration.inMilliseconds * 0.8).round()
        : _viewCountThreshold.inMilliseconds;

    _viewTimers[index] = Timer(Duration(milliseconds: viewThreshold), () async {
      if (!mounted) return;

      if (isPlaying && (_viewsCounted[index] != true) && _currentIndex == index) {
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
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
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
    _cleanupAllResources();
    _tipSubscription?.cancel();
    _tipDismissTimer?.cancel();
    _chatService?.dispose();
    _tipQueue.clear();
    _viewerCountSubscription?.cancel();
    _standardPlayerKeys.clear();
    _vrPlayerKeys.clear();
    super.dispose();
  }

  void _cleanupAllResources() {
    // Dispose all controllers
    for (var controller in _standardControllers.values) {
      controller.dispose();
    }
    for (var controller in _vrControllers.values) {
      controller.dispose();
    }
    
    // Cancel all timers
    _inactivityTimer?.cancel();
    _watchTimer?.cancel();
    for (var timer in _viewTimers.values) {
      timer?.cancel();
    }
    
    // Clear all maps
    _standardControllers.clear();
    _vrControllers.clear();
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
    print("Pausing all videos");
    for (var controller in _standardControllers.values) {
      if ((controller).value.isPlaying) {
        (controller).pause();
      }
    }
    for (var controller in _vrControllers.values) {
      if ((controller).value.isPlaying) {
        (controller).pause();
      }
    }
  }

  void _playCurrentVideo() {
    print("Playing current video");
    if (_standardVideoIndices.contains(_currentIndex)) {
      final controller = _standardControllers[_currentIndex];
      if (controller != null && !(controller).value.isPlaying) {
        (controller).play();
      }
    } else {
      final controller = _vrControllers[_currentIndex];
      if (controller != null && !(controller).value.isPlaying) {
        (controller).play();
      }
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
    if (!widget.enableRecommendations || _currentIndex < _visionList.length - 1)
      return;

    try {
      final visionProvider =
          Provider.of<VisionProvider>(context, listen: false);
      final nextPage = (_visionList.length ~/ 10) + 1;

      final newVisions =
          await visionProvider.getRecommendedVisions(page: nextPage);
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

  void _showVisionDescriptionBottomSheet(Vision vision) {
    debugPrint(
        'Opening vision description bottom sheet for vision ${vision.pk}');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => VisionDescriptionBottomSheet(
        description: vision.description,
        host: vision.creator!,
        guests: const [],
        onReport: () {
          Navigator.pop(context);
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (context) => ReportBottomSheet(
              type: 'vision',
              reportedUserId: vision.creator!.pk,
              visionId: vision.pk,
            ),
          );
        },
        onTip: () {
          debugPrint(
              'Tip button pressed in description sheet for vision ${vision.pk}');
          Navigator.pop(context); // Close description sheet
          _showTipBottomSheet(vision);
        },
      ),
    );
  }

  void _showShareBottomSheet() {
    final vision = _visionList[_currentIndex];
    final controller = _standardVideoIndices.contains(_currentIndex) 
        ? _standardControllers[_currentIndex]
        : _vrControllers[_currentIndex];

    // Use the existing key instead of creating a new one
    final playerKey = _standardVideoIndices.contains(_currentIndex)
        ? _standardPlayerKeys[_currentIndex]
        : _vrPlayerKeys[_currentIndex];

    if (playerKey == null) {
      debugPrint('Warning: No player key found for index $_currentIndex');
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ShareBottomSheet(
        videoUrl: vision.url,
        parentContext: context,
        playerController: controller,
        playerKey: playerKey,
        aspectRatio: vision.aspectRatio,
        stereoMapping: vision.stereoMapping,
        vision: vision,
        onInstagramShare: () {
          Navigator.pop(context);
        },
        onTikTokShare: () {
          Navigator.pop(context);
        },
        onTwitterShare: () {
          Navigator.pop(context);
        },
        onOtherShare: () {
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
            PollItem(
                text: "Option 1", percentage: 30, selected: false, votes: 30),
            PollItem(
                text: "Option 2", percentage: 70, selected: true, votes: 70),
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
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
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

  void _showChatModal(Vision vision) {
    debugPrint('Opening chat modal for vision ${vision.pk}');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: ChatModal(
          vision: vision,
          onTipPressed: () {
            debugPrint(
                'Tip button pressed in chat modal for vision ${vision.pk}');
            Navigator.pop(context); // Close chat modal
            _showTipBottomSheet(vision);
          },
        ),
      ),
    );
  }

  void _showCommentModal(Vision vision) {
    debugPrint('Opening comment modal for vision ${vision.pk}');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: CommentModal(
          visionId: vision.pk,
          onTipPressed: () {
            debugPrint(
                'Tip button pressed in comment modal for vision ${vision.pk}');
            Navigator.pop(context); // Close comment modal
            _showTipBottomSheet(vision);
          },
        ),
      ),
    );
  }

  void _initializeTipListener() {
    final vision = widget.singleVision ?? _visionList[_currentIndex];
    if (!vision.live) return;

    _chatService = LiveChatService();
    _chatService?.initializeChat(vision);
    _tipSubscription = _chatService?.getTipMessages().listen((messages) {
      if (messages.isNotEmpty && mounted) {
        setState(() {
          // Add new tips to the queue
          _tipQueue.addAll(messages);
        });
        // Start showing tips if not already showing
        if (!_isShowingTip) {
          _showNextTip();
        }
      }
    });
  }

  void _showNextTip() {
    if (_tipQueue.isEmpty || !mounted) {
      _isShowingTip = false;
      return;
    }

    _isShowingTip = true;
    setState(() {
      _currentTipMessage = _tipQueue.removeFirst();
    });

    // Start timer to show the next tip
    _tipDismissTimer?.cancel();
    _tipDismissTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        setState(() => _currentTipMessage = null);
        // Wait a short moment before showing the next tip
        Timer(const Duration(milliseconds: 500), _showNextTip);
      }
    });
  }

  void _dismissTipNotification() {
    _tipDismissTimer?.cancel();
    if (mounted) {
      setState(() => _currentTipMessage = null);
      // Show next tip after a short delay
      Timer(const Duration(milliseconds: 500), _showNextTip);
    }
  }

  Future<void> _handleSendTip(
      Vision vision, String message, double amount) async {
    if (vision.creator == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Creator not found')),
      );
      return;
    }

    try {
      // Send tip through payments provider
      await Provider.of<PaymentsProvider>(context, listen: false).sendTip(
        amount: amount,
        creatorId: vision.creator!.pk,
        commentText: message,
      );

      // Get user info for chat message
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('user_id');
      final username = prefs.getString('username');
      final profilePicUrl = prefs.getString('profile_pic_url');
      final isVerified = prefs.getBool('is_verified') ?? false;

      if (userId != null && username != null) {
        // Initialize chat service if not already initialized
        if (_chatService == null) {
          _chatService = LiveChatService();
          _chatService?.initializeChat(vision);
        }

        // Send tip message to chat
        await _chatService?.sendTipMessage(
          userId: userId,
          username: username,
          message: message,
          profilePicUrl: profilePicUrl ?? '',
          isVerified: isVerified,
          amount: amount,
        );

        debugPrint('Tip message sent to chat: $message, amount: $amount');
      }

      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Flexible(
              child: Text('Watch Vision Tip sent successfully!'),
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error sending tip: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Flexible(
              child: Text('Failed to send tip: ${e.toString()}'),
            ),
          ),
        );
      }
    }
  }

  void _showTipBottomSheet(Vision vision) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => TipBottomSheet(
        onSendTip: (message, amount) => _handleSendTip(vision, message, amount),
      ),
    );
  }

  void _recenterVRView(int index) {
    _vrPlayerKeys[index]?.currentState?.recenterView();
  }

  void _toggleGyroscope(int index) {
    final newState = _vrPlayerKeys[index]?.currentState?.toggleGyroscope();
    setState(() {
      // Force rebuild with new state
      if (mounted && newState != null) {
        // The state update will trigger a rebuild with the new gyroscope state
      }
    });
  }

  void _initializeViewerCount(Vision vision) {
    _chatService = LiveChatService();
    _chatService?.initializeChat(vision);
    
    _viewerCountSubscription?.cancel();
    _viewerCountSubscription = _chatService?.viewerCountStream.listen((count) {
      if (mounted) {
        setState(() => _viewerCount = count);
      }
    });
  }

  void _toggleChatOverlay() {
    setState(() {
      _isChatOverlayVisible = !_isChatOverlayVisible;
    });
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
            body: Padding(
              padding: EdgeInsets.only(
                bottom: widget.showCloseButton ? 0 : 0,
              ),
              child: Stack(
                children: [
                  _buildPageView(),
                  if (_currentTipMessage != null)
                    Positioned(
                      top: MediaQuery.of(context).padding.top + 16,
                      left: 0,
                      right: 0,
                      child: TipNotification(
                        tipMessage: _currentTipMessage!,
                        onDismiss: _dismissTipNotification,
                      ),
                    ),
                  if (!widget.showCloseButton) // Only show in highlights mode
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        height: 3,
                        child: LinearProgressIndicator(
                          value: _getVideoProgress(_currentIndex),
                          backgroundColor: Colors.grey.withOpacity(0.3),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    )
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPageView() {
    return PageView.builder(
      scrollDirection: Axis.vertical,
      controller: _pageController,
      itemCount: _visionList.length,
      onPageChanged: _onPageChanged,
      itemBuilder: (context, index) => _buildVisionPage(index),
    );
  }

  Widget _buildVisionPage(int index) {
    final vision = _visionList[index];
    final mediaFormat = _getMediaFormat(
      vision.aspectRatio ?? '',
      vision.stereoMapping ?? ''
    );
    final isStandardVideo = mediaFormat == vr_player.MediaFormat.STANDARD;

    // Handle Google Drive URLs
    String videoUrl = vision.url;
    Map<String, String> headers = {};
    
    if (vision.url.contains('www.googleapis.com/drive') && widget.authToken != null) {
      videoUrl = vision.url;
      if (!videoUrl.contains('alt=media')) {
        videoUrl = '${videoUrl}alt=media';
      }
      if (!videoUrl.contains('key=')) {
        videoUrl = '${videoUrl}&key=AIzaSyArcdNRJYUBwwL30WqdX1JmiK7oNOWF4pQ';
      }
      
      // Use the auth token passed from the picker
      headers = {
        'Authorization': 'Bearer ${widget.authToken}',
      };

      print('Final video URL: $videoUrl');
      print('Headers: $headers');
    }

    final standardController = _standardControllers[index];
    final vrController = _vrControllers[index];
    
    // If this is an interactive vision with story nodes, use InteractiveVisionStoryPage
    if (vision.isInteractive &&
        vision.storyNodes != null &&
        vision.storyNodes!.isNotEmpty) {
      return InteractiveVisionStoryPage(
        storyNodes: vision.storyNodes!,
        aspectRatio: vision.aspectRatio ?? '16:9',
        stereoMapping: vision.stereoMapping ?? 'Mono',
        videoStyle: 'Fill',
        isTesting: widget.isTesting,
      );
    }

    // Show error state if video failed to initialize
    if (_hasVideoError[index] == true) {
      return VisionErrorDisplay(
        errorMessage: _errorMessages[index],
        onRetry: () {
          setState(() {
            _hasVideoError[index] = false;
            _errorMessages[index] = null;
          });
          _initializeVideoPlayer(index);
        },
      );
    }

    // Show shimmer loading state when video is not ready
    if ((isStandardVideo && (standardController == null || !standardController.value.isInitialized)) ||
        (!isStandardVideo && (vrController == null || !vrController.value.isInitialized))) {
      return const ShimmerHighlightScreen();
    }

    return GestureDetector(
      onTap: () {
        if (!widget.showControls && index == _currentIndex) {
          // For highlights mode (no controls)
          if (_controlsVisible) {
            if (!vision.live) {
              // If controls are visible, toggle play/pause (only for non-live content)
              if (isStandardVideo && standardController != null) {
                setState(() {
                  if (standardController.value.isPlaying) {
                    standardController.pause();
                  } else {
                    standardController.play();
                  }
                });
              } else if (!isStandardVideo && vrController != null) {
                setState(() {
                  if (vrController.value.isPlaying) {
                    vrController.pause();
                  } else {
                    vrController.play();
                  }
                });
              }
            } else {
              // For live content, just hide controls
              setState(() => _controlsVisible = false);
              _fadeController.forward();
            }
          } else {
            // If controls are hidden, show them
            setState(() => _controlsVisible = true);
            _startInactivityTimer();
          }
        } else if (widget.showControls) {
          // For normal mode with controls
          setState(() => _controlsVisible = true);
          _startInactivityTimer();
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
          else if ((isStandardVideo && standardController?.value.isInitialized == true) ||
                   (!isStandardVideo && vrController?.value.isInitialized == true))
            isStandardVideo && standardController != null
              ? StandardVideoPlayer(
                  key: _standardPlayerKeys[index],
                  controller: standardController,
                  onError: (error) {
                    setState(() {
                      _hasVideoError[index] = true;
                      _errorMessages[index] = error.toString();
                    });
                  },
                )
              : vrController != null
                  ? VRVideoPlayer(
                      key: _vrPlayerKeys[index],
                      controller: vrController,
                      mediaFormat: mediaFormat,
                      onError: (error) {
                        setState(() {
                          _hasVideoError[index] = true;
                          _errorMessages[index] = error.toString();
                        });
                      },
                      fullscreen: _isFullscreen,
                    )
                  : const SizedBox.shrink(),
          // Overlay controls: if in fullscreen, show minimal overlay; else show full overlay controls.
          if (_isFullscreen)
            _buildFullscreenOverlay(
                vision,
                isStandardVideo,
                isStandardVideo ? standardController : vrController)
          else if (_controlsVisible)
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

                  // Action buttons
                  Positioned(
                    top: MediaQuery.of(context).size.height * 0.15,
                    left: 0,
                    right: 0,
                    child: VisionActionButtons(
                      vision: vision,
                      isTesting: widget.isTesting,
                      onInfoPressed: () {
                        if (widget.isTesting) return;
                        _showVisionDescriptionBottomSheet(vision);
                      },
                      onSharePressed: () {
                        if (widget.isTesting) return;
                        _showShareBottomSheet();
                      },
                      onPollPressed: () {
                        if (widget.isTesting) return;
                        _showPollResultsDialog();
                      },
                      onVRPressed: () {
                        if (widget.isTesting) return;
                        _showVRSupportedBottomSheet();
                      },
                      onRecenterPressed: (vision.aspectRatio == 'VR180' ||
                              vision.aspectRatio == 'VR360')
                          ? () => _recenterVRView(_currentIndex)
                          : null,
                      onGyroscopeToggle: (vision.aspectRatio == 'VR180' ||
                              vision.aspectRatio == 'VR360')
                          ? () => _toggleGyroscope(_currentIndex)
                          : null,
                      isGyroscopeEnabled: _vrPlayerKeys[_currentIndex]
                          ?.currentState
                          ?.isGyroscopeEnabled,
                      onChatToggle: () { _toggleChatOverlay(); },
                      isChatOverlayActive: _isChatOverlayVisible
                    ),
                  ),

                  // Video controls
                  if ((standardController != null || vrController != null) && !vision.live && widget.showControls)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: MediaQuery.of(context).size.height * 0.15,
                      child: VisionControls(
                        controller: isStandardVideo ? standardController : vrController,
                        onClose: () => Navigator.pop(context),
                        isLive: vision.live,
                        onPlayPause: () {
                          if (isStandardVideo && standardController != null) {
                            setState(() {
                              if (standardController.value.isPlaying) {
                                standardController.pause();
                              } else {
                                standardController.play();
                              }
                            });
                          } else if (!isStandardVideo && vrController != null) {
                            setState(() {
                              if (vrController.value.isPlaying) {
                                vrController.pause();
                              } else {
                                vrController.play();
                              }
                            });
                          }
                        },
                      ),
                    ),

                  // Description
                  if (!_isChatOverlayVisible)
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
                  // if (widget.enableChat && vision.live)
                  //   IconButton(
                  //     icon: const Icon(Icons.chat_bubble_outline,
                  //         color: Colors.white),
                  //     onPressed: widget.isTesting
                  //         ? null
                  //         : () => _showChatModal(vision),
                  //   ),
                ],
              ),
            ),
          // Show pause icon when video is paused in highlights mode
          if (!widget.showControls && 
              !vision.live && 
              index == _currentIndex && 
              _isCurrentVideoPaused(index))
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.pause,
                  color: Colors.white,
                  size: 40,
                ),
              ),
            ),
          if (_visionList.isNotEmpty && _visionList[_currentIndex].live && _isChatOverlayVisible)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: ChatModal(
                vision: _visionList[_currentIndex],
                isOverlay: true,
                onTipPressed: () => _showTipBottomSheet(_visionList[_currentIndex]),
              ),
            )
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
                  ? CachedNetworkImageProvider(vision.creator!.profilePicUrl!)
                  : null,
              child: vision.creator?.profilePicUrl == null
                  ? Text(
                      vision.creator?.username?.substring(0, 1).toUpperCase() ?? '')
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
            if (vision.live) ...[
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  children: [
                    const Text(
                      'LIVE',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    if (_viewerCount > 0) ...[
                      const SizedBox(width: 4),
                      Container(
                        width: 1,
                        height: 12,
                        color: Colors.white.withOpacity(0.5),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$_viewerCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
        if (widget.showCloseButton)
          Row(
            children: [
              if (!_isFullscreen)
                IconButton(
                  icon: const Icon(Icons.fullscreen_outlined, color: Colors.white),
                  onPressed: () => _toggleFullscreen(true),
                ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
      ],
    );
  }

  void _onPageChanged(int index) async {
    if (!mounted || !widget.isActive) {
      _cleanupAllResources();
      return;
    }

    // Cancel current view timer and viewer count subscription
    _viewTimers[_currentIndex]?.cancel();
    _viewerCountSubscription?.cancel();

    // Pause current video first (skip for interactive visions)
    if (!_visionList[_currentIndex].isInteractive) {
      if (_standardControllers.containsKey(_currentIndex)) {
        await _standardControllers[_currentIndex]?.pause();
      } else if (_vrControllers.containsKey(_currentIndex)) {
        await _vrControllers[_currentIndex]?.pause();
      }
    }

    final previousIndex = _currentIndex;
    final isScrollingBack = index < previousIndex;

    // Create keys for the new index if they don't exist
    if (!_standardPlayerKeys.containsKey(index)) {
      _standardPlayerKeys[index] = GlobalKey();
    }
    if (!_vrPlayerKeys.containsKey(index)) {
      _vrPlayerKeys[index] = GlobalKey<VRVideoPlayerState>();
    }

    setState(() {
      _currentIndex = index;
    });

    // Cleanup distant controllers before initializing new ones
    await _cleanupDistantControllers(index);

    // Initialize current video if needed (skip for interactive visions)
    final currentVision = _visionList[index];
    if (!currentVision.isInteractive) {
      bool needsInitialization = !_standardControllers.containsKey(index) && 
                               !_vrControllers.containsKey(index);
      
      if (needsInitialization) {
        await _initializeVideoPlayer(index);
      } else {
        // Reset and play existing controller
        final standardController = _standardControllers[index];
        final vrController = _vrControllers[index];
        
        if (standardController != null) {
          await standardController.seekTo(Duration.zero);
          await standardController.play();
          _handleViewCount(index);
        } else if (vrController != null) {
          await vrController.seekTo(Duration.zero);
          await vrController.play();
          _handleViewCount(index);
        }
      }
    }

    // Only preload one video ahead and one behind
    final preloadIndices = [
      if (index > 0) index - 1,
      if (index < _visionList.length - 1) index + 1,
    ];

    // Create keys for preload indices
    for (final nextIndex in preloadIndices) {
      if (!_standardPlayerKeys.containsKey(nextIndex)) {
        _standardPlayerKeys[nextIndex] = GlobalKey();
      }
      if (!_vrPlayerKeys.containsKey(nextIndex)) {
        _vrPlayerKeys[nextIndex] = GlobalKey<VRVideoPlayerState>();
      }
    }

    for (final nextIndex in preloadIndices) {
      if (!_standardControllers.containsKey(nextIndex) && 
          !_vrControllers.containsKey(nextIndex) &&
          !_visionList[nextIndex].isInteractive) {
        await _initializeVideoPlayer(nextIndex);
      }
    }

    // Load more recommendations if needed
    if (!isScrollingBack && index >= _visionList.length - 2) {
      _loadMoreRecommendations();
    }

    // Initialize viewer count for new live vision
    if (_visionList[index].live) {
      _initializeViewerCount(_visionList[index]);
    }
  }

  Future<void> _cleanupDistantControllers(int currentIndex) async {
    final allIndices = {..._standardControllers.keys, ..._vrControllers.keys};
    
    // Keep only current index and adjacent indices
    final indicesToCleanup = allIndices.where((index) => 
      (index - currentIndex).abs() > 1 // Only keep current and adjacent
    ).toList();

    for (var index in indicesToCleanup) {
      await _cleanupControllerAtIndex(index);
    }
  }

  // Add method to cleanup controllers when inactive
  void _cleanupInactiveControllers() async {
    // Dispose all controllers when inactive
    final allIndices = {
      ..._standardControllers.keys,
      ..._vrControllers.keys,
    };

    for (var index in allIndices) {
      await _cleanupControllerAtIndex(index);
    }
  }

  // Add method to check if current video is paused
  bool _isCurrentVideoPaused(int index) {
    final standardController = _standardControllers[index];
    final vrController = _vrControllers[index];
    
    if (standardController != null && standardController.value.isInitialized) {
      return !standardController.value.isPlaying;
    } else if (vrController != null && vrController.value.isInitialized) {
      return !vrController.value.isPlaying;
    }
    return false;
  }

  // Add method to add listeners for video state
  void _addVideoStateListeners(int index) {
    final standardController = _standardControllers[index];
    final vrController = _vrControllers[index];

    if (standardController != null) {
      standardController.addListener(() {
        if (mounted) {
          // Check if video ended and loop if needed
          if (standardController.value.position >= standardController.value.duration 
            && !_visionList[index].isInteractive && !_visionList[index].live) {
            standardController.seekTo(Duration.zero);
            standardController.play();
          }
          setState(() {}); // Trigger rebuild to update progress
        }
      });
    }

    if (vrController != null) {
      vrController.addListener(() {
        if (mounted) {
          // Check if video ended and loop if needed
          if (vrController.value.position >= vrController.value.duration 
            && !_visionList[index].isInteractive && !_visionList[index].live) {
            vrController.seekTo(Duration.zero);
            vrController.play();
          }
          setState(() {}); // Trigger rebuild to update progress
        }
      });
    }
  }

  // Add a method to get video progress
  double _getVideoProgress(int index) {
    if (_standardVideoIndices.contains(index)) {
      final controller = _standardControllers[index];
      if (controller != null && controller.value.duration.inMilliseconds > 0) {
        return controller.value.position.inMilliseconds / 
               controller.value.duration.inMilliseconds;
      }
    } else {
      final controller = _vrControllers[index];
      if (controller != null && controller.value.duration.inMilliseconds > 0) {
        return controller.value.position.inMilliseconds / 
               controller.value.duration.inMilliseconds;
      }
    }
    return 0.0;
  }

  // Add method to toggle fullscreen mode
  void _toggleFullscreen(bool fullscreen) {
    bool wasChatVisible = _isChatOverlayVisible;
    setState(() {
      _isFullscreen = fullscreen;
      if (fullscreen) {
        // Hide chat when entering fullscreen
        _isChatOverlayVisible = false;
      } else if (wasChatVisible) {
        // Restore chat visibility when exiting fullscreen
        _isChatOverlayVisible = true;
      }
    });
    if (fullscreen) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    }
  }

  Widget _buildFullscreenOverlay(Vision vision, bool isStandardVideo, dynamic controller) {
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          ignoring: !_controlsVisible,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // VR controls at top left
                Positioned(
                  top: MediaQuery.of(context).padding.top + 16,
                  left: 16,
                  child: Row(
                    children: [
                      // Only show gyro button for VR videos
                      if (vision.aspectRatio == 'VR180' || vision.aspectRatio == 'VR360')
                        SquareIconTextButton(
                          icon: Icon(
                            _vrPlayerKeys[_currentIndex]?.currentState?.isGyroscopeEnabled == true 
                                ? Icons.screen_rotation 
                                : Icons.screen_rotation_outlined,
                            color: Colors.white,
                            size: 24,
                          ),
                          text: _vrPlayerKeys[_currentIndex]?.currentState?.isGyroscopeEnabled == true 
                                ? 'Gyro On' 
                                : 'Gyro Off',
                          onPressed: () => _toggleGyroscope(_currentIndex),
                          size: 60,
                          color: _vrPlayerKeys[_currentIndex]?.currentState?.isGyroscopeEnabled == true 
                                ? Theme.of(context).primaryColor.withOpacity(0.2)
                                : null,
                        ),
                      if (vision.aspectRatio == 'VR180' || vision.aspectRatio == 'VR360')
                        Padding(
                          padding: _isFullscreen ? const EdgeInsets.only(left: 16) : const EdgeInsets.only(left: 0),
                          child: SquareIconTextButton(
                            icon: const Icon(Icons.center_focus_strong, color: Colors.white, size: 24),
                            text: 'Recenter',
                            onPressed: () => _recenterVRView(_currentIndex),
                            size: 60,
                          ),
                        ),
                    ],
                  ),
                ),
                // Exit fullscreen button at top right
                Positioned(
                  top: MediaQuery.of(context).padding.top + 16,
                  right: 16,
                  child: IconButton(
                    icon: const Icon(Icons.fullscreen_exit, color: Colors.white, size: 30),
                    onPressed: () => _toggleFullscreen(false),
                  ),
                ),
                // For non-live content, show VisionControls at the bottom.
                if (!vision.live)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: VisionControls(
                      controller: controller,
                      onClose: () => _toggleFullscreen(false),
                      isLive: vision.live,
                      onPlayPause: () {
                        if (isStandardVideo && controller != null) {
                          setState(() {
                            if (controller.value.isPlaying) {
                              controller.pause();
                            } else {
                              controller.play();
                            }
                          });
                        } else if (!isStandardVideo && controller != null) {
                          setState(() {
                            if (controller.value.isPlaying) {
                              controller.pause();
                            } else {
                              controller.play();
                            }
                          });
                        }
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
