import 'dart:async';
import 'dart:collection';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:keyboard_detection/keyboard_detection.dart';
import 'package:pov/models/chat_message.dart';
import 'package:pov/models/poll.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/providers/CommentProvider.dart';
import 'package:pov/providers/PaymentsProvider.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/screens/profile_screens/connect_vr_screen.dart';
import 'package:pov/screens/spectator_screens/interactive_story_page.dart';
import 'package:pov/utils/app_state.dart';
import 'package:pov/utils/standard_video_player.dart';
import 'package:pov/utils/vr_video_player.dart';
import 'package:pov/widgets/bottomsheets/breakreminder_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/report_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/share_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/tip_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/visiondescription_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/vrsupported_bottomsheet.dart';
import 'package:pov/widgets/buttons/SquareIconTextButton.dart';
import 'package:pov/widgets/buttons/GenericButton.dart';
import 'package:pov/widgets/chat/chat_modal.dart';
import 'package:pov/widgets/chat/chat_overlay.dart';
import 'package:pov/widgets/comments/CommentModal.dart';
import 'package:pov/widgets/dialogs/poll_results_dialog.dart';
import 'package:pov/widgets/visions/creator_vision_controls.dart';
import 'package:pov/widgets/visions/vision_action_buttons.dart';
import 'package:pov/widgets/visions/vision_controls.dart';
import 'package:pov/widgets/visions/vision_description.dart';
import 'package:pov/widgets/visions/vision_error_display.dart';
import 'package:pov/widgets/visions/ShimmerHighlightScreen.dart';
import 'package:pov/widgets/tips/tip_notification.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart' as standard_player;
import 'package:video_player_extra/video_player.dart' as vr_player;
import 'package:pov/services/live_chat_service.dart';
import 'package:pov/widgets/bottomsheets/subscribtionbottomsheet.dart';
import 'package:pov/widgets/bottomsheets/purchase_payperview_bottomsheet.dart';

/// A page that plays a single Vision.
/// 
/// This screen supports VR playback, gyroscope toggling, chat overlay, tip
/// notifications, highlight features, and all the vision controls.
class WatchSingleVisionPage extends StatefulWidget {
  final Vision vision;
  final bool enableChat;
  final bool showControls;
  final bool isActive;
  final bool isTesting;
  final String? authToken;
  final bool isCreator;

  // NEW: fullscreen parameters to receive default and callback.
  final bool isFullscreen;
  final ValueChanged<bool>? onFullscreenChanged;

  const WatchSingleVisionPage({
    Key? key,
    required this.vision,
    this.enableChat = true,
    this.showControls = true,
    this.isActive = true,
    this.isTesting = false,
    this.authToken,
    this.isCreator = false,
    this.isFullscreen = false, // default value
    this.onFullscreenChanged,  // callback when fullscreen toggles
  }) : super(key: key);

  @override
  WatchSingleVisionPageState createState() => WatchSingleVisionPageState();
}

class WatchSingleVisionPageState extends State<WatchSingleVisionPage>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  // Video controllers (only one vision, so a single controller/keys are used)
  standard_player.VideoPlayerController? _standardController;
  vr_player.VideoPlayerController? _vrController;
  GlobalKey? _standardPlayerKey;
  GlobalKey<VRVideoPlayerState>? _vrPlayerKey;

  // Visibility and keyboard state
  bool _controlsVisible = true;
  KeyboardState keyboardState = KeyboardState.hidden;

  // Error tracking
  bool _hasVideoError = false;
  String? _errorMessage;

  // View counting (for analytics)
  bool _viewCounted = false;
  Timer? _viewTimer;

  // Timers for inactivity and watching
  Timer? _inactivityTimer;
  Timer? _watchTimer;
  int _watchingHours = 0;

  // Constants
  static const Duration _viewCountThreshold = Duration(seconds: 30);
  static const Duration _controlsFadeDuration = Duration(seconds: 3);
  static const Duration _controlsVisibleDuration = Duration(seconds: 8);

  // Fade animation for controls
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // Init error state
  String? _initError;

  // Tip and chat notifications
  ChatMessage? _currentTipMessage;
  StreamSubscription<List<ChatMessage>>? _tipSubscription;
  Timer? _tipDismissTimer;
  LiveChatService? _chatService;
  final Queue<ChatMessage> _tipQueue = Queue<ChatMessage>();
  bool _isShowingTip = false;

  // Viewer count state (for live visions)
  int _viewerCount = 0;
  StreamSubscription<int>? _viewerCountSubscription;

  // Fullscreen / chat overlay state
  late bool _isFullscreen;
  bool _isChatOverlayVisible = false;
  
  // Add these variables for preview functionality
  bool _isPreviewMode = false;
  Timer? _previewTimer;
  bool _showingPaymentOptions = false;

  // Add these new variables for creator functionality
  Duration _startTime = const Duration(seconds: 15);
  Duration _endTime = const Duration(seconds: 30);
  String _selectedAccess = 'Premium Only';
  bool _isSelectingRange = false;
  bool _isCreatingHighlight = false;

  @override
  void initState() {
    super.initState();
    _standardPlayerKey = GlobalKey();
    _vrPlayerKey = GlobalKey<VRVideoPlayerState>();

    // NEW: Initialize fullscreen state from widget.
    _isFullscreen = widget.isFullscreen;
    
    // Check if the vision is locked and enable preview mode
    _isPreviewMode = widget.vision.isLocked;

    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeFadeAnimation();
      _initializeBasics();
      _initializeTipListener();
    });
  }

  @override
  void didUpdateWidget(WatchSingleVisionPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    // NEW: synchronize fullscreen state if parent changes it.
    if (oldWidget.isFullscreen != widget.isFullscreen) {
      setState(() {
        _isFullscreen = widget.isFullscreen;
      });
    }
    
    // Handle active state changes
    if (oldWidget.isActive != widget.isActive) {
      if (!widget.isActive) {
        _pauseVideo();
      } else {
        _playVideo();
      }
    }
  }

  void _initializeBasics() {
    try {
      AppState.isHighlightsActive.addListener(_handleHighlightsActive);

      // Initialize the video player for the single vision
      _initializeVideoPlayer();

      // If live, initialize the viewer count for the vision.
      if (widget.vision.live) {
        _initializeViewerCount(widget.vision);
      }
      _startInactivityTimer();
      _startWatchTimer();
    } catch (e) {
      debugPrint('Error initializing screen: $e');
      setState(() {
        _initError = 'Failed to initialize the screen. Please try again.';
      });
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

  Future<void> _initializeVideoPlayer() async {
    // Skip video initialization for interactive visions.
    if (widget.vision.isInteractive &&
        widget.vision.storyNodes != null &&
        widget.vision.storyNodes!.isNotEmpty) {
      return;
    }

    // Avoid reinitializing if already set up.
    if ((_standardController != null && _standardController!.value.isInitialized) ||
        (_vrController != null && _vrController!.value.isInitialized)) {
      return;
    }

    try {
      final vision = widget.vision;
      debugPrint('Initializing video: ${vision.url}');
      await Future.delayed(const Duration(milliseconds: 100));

      // Determine video format
      final int mediaFormat =
          _getMediaFormat(vision.aspectRatio ?? '', vision.stereoMapping ?? '');
      final bool isStandardVideo = mediaFormat == vr_player.MediaFormat.STANDARD;

      // Handle Google Drive URLs (inject alt, key, quality, and auth token)
      String videoUrl = vision.url;
      Map<String, String> headers = {};
      if (vision.url.contains('www.googleapis.com/drive') && widget.authToken != null) {
        if (!videoUrl.contains('alt=media')) {
          videoUrl = '${videoUrl}alt=media';
        }
        if (!videoUrl.contains('key=')) {
          videoUrl = '$videoUrl&key=AIzaSyArcdNRJYUBwwL30WqdX1JmiK7oNOWF4pQ';
        }
        if (!videoUrl.contains('quality=')) {
          videoUrl = '$videoUrl&quality=hd1080';
        }
        headers = {
          'Authorization': 'Bearer ${widget.authToken}',
        };
      }

      if (isStandardVideo) {
        final controller = standard_player.VideoPlayerController.network(
          videoUrl,
          httpHeaders: headers,
        );

        controller.addListener(() {
          if (controller.value.hasError) {
            debugPrint('Video player error: ${controller.value.errorDescription}');
            if (mounted) {
              setState(() {
                _hasVideoError = true;
                _errorMessage = controller.value.errorDescription ?? 'Video playback error occurred';
              });
            }
          }
          
          // Add position listener for preview mode
          if (_isPreviewMode && !_showingPaymentOptions && mounted) {
            if (controller.value.position.inSeconds >= 10) {
              _pauseVideo();
              _showPaymentOptions();
            }
          }
        });

        try {
          await controller.initialize().timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              if (mounted) {
                setState(() {
                  _hasVideoError = true;
                  _errorMessage = 'Video initialization timed out';
                });
              }
              throw TimeoutException('Video initialization timed out');
            },
          );
          if (!mounted) {
            await controller.dispose();
            return;
          }
          
          // Check if vision has a duration already
          if (widget.vision.duration == 0) {
            // No duration set yet - extract it once and persist it for all users
            final videoDuration = controller.value.duration.inSeconds;
            if (videoDuration > 0) {
              debugPrint('🔄 Vision ${widget.vision.pk} has no duration set (showing as Loading...). Setting to $videoDuration seconds');
              // Get the VisionProvider to update the duration
              final visionProvider = Provider.of<VisionProvider>(context, listen: false);
              visionProvider.updateVisionDuration(widget.vision.pk, videoDuration);
              debugPrint('✅ Persisted permanent duration for vision ${widget.vision.pk}');
            }
          } else {
            // Duration already set, no need to recalculate
            debugPrint('✓ Vision ${widget.vision.pk} already has duration: ${widget.vision.duration} seconds');
          }
          
          setState(() {
            _standardController = controller;
            _hasVideoError = false;
            _errorMessage = null;
          });
          // Only play if this page is active
          if (widget.isActive) {
            controller.play();
            _handleViewCount();

            // Start preview timer if in preview mode
            if (_isPreviewMode) {
              _previewTimer?.cancel();
              _previewTimer = Timer(const Duration(seconds: 10), () {
                if (mounted && !_showingPaymentOptions) {
                  _pauseVideo();
                  _showPaymentOptions();
                }
              });
            }
          }
          _addVideoStateListeners();
        } catch (e) {
          debugPrint('Error initializing standard video: $e');
          await controller.dispose();
          if (mounted) {
            setState(() {
              _hasVideoError = true;
              _errorMessage = 'Failed to load video: ${e.toString()}';
            });
          }
          rethrow;
        }
      } else {
        // VR video controller
        if (_vrController != null) return;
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
              _hasVideoError = true;
              _errorMessage = controller.value.errorDescription ?? 'Video playback error occurred';
            });
          }
          
          // Add position listener for preview mode
          if (_isPreviewMode && !_showingPaymentOptions && mounted) {
            if (controller.value.position.inSeconds >= 10) {
              _pauseVideo();
              _showPaymentOptions();
            }
          }
        });

        try {
          await controller.initialize().timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              if (mounted) {
                setState(() {
                  _hasVideoError = true;
                  _errorMessage = 'Video initialization timed out';
                });
              }
              throw TimeoutException('Video initialization timed out');
            },
          );
          if (!mounted) {
            await controller.dispose();
            return;
          }
          
          // Check if vision has a duration already
          if (widget.vision.duration == 0) {
            // No duration set yet - extract it once and persist it for all users
            final videoDuration = controller.value.duration.inSeconds;
            if (videoDuration > 0) {
              debugPrint('🔄 Vision ${widget.vision.pk} has no duration set (showing as Loading...). Setting to $videoDuration seconds');
              // Get the VisionProvider to update the duration
              final visionProvider = Provider.of<VisionProvider>(context, listen: false);
              visionProvider.updateVisionDuration(widget.vision.pk, videoDuration);
              debugPrint('✅ Persisted permanent duration for vision ${widget.vision.pk}');
            }
          } else {
            // Duration already set, no need to recalculate
            debugPrint('✓ Vision ${widget.vision.pk} already has duration: ${widget.vision.duration} seconds');
          }
          
          setState(() {
            _vrController = controller;
            _hasVideoError = false;
            _errorMessage = null;
          });
          // Only play if this page is active
          if (widget.isActive) {
            controller.play();
            _handleViewCount();

            // Start preview timer if in preview mode
            if (_isPreviewMode) {
              _previewTimer?.cancel();
              _previewTimer = Timer(const Duration(seconds: 10), () {
                if (mounted && !_showingPaymentOptions) {
                  _pauseVideo();
                  _showPaymentOptions();
                }
              });
            }
          }
          _addVideoStateListeners();
        } catch (e) {
          debugPrint('Error initializing VR video: $e');
          await controller.dispose();
          if (mounted) {
            setState(() {
              _hasVideoError = true;
              _errorMessage = 'Failed to load video: ${e.toString()}';
            });
          }
          rethrow;
        }
      }
    } catch (e, stack) {
      debugPrint('Error initializing video: $e\n$stack');
      if (!mounted) return;
      setState(() {
        _hasVideoError = true;
        _errorMessage = 'Unable to play this video. Please try again.';
      });
    }
  }

  Future<void> _cleanupController() async {
    try {
      if (_standardController != null) {
        await _standardController!.pause();
        _standardController!.removeListener(() {});
        await _standardController!.dispose();
        setState(() {
          _standardController = null;
        });
      }
      if (_vrController != null) {
        await _vrController!.pause();
        _vrController!.removeListener(() {});
        await _vrController!.dispose();
        setState(() {
          _vrController = null;
        });
      }
      setState(() {
        _hasVideoError = false;
        _errorMessage = null;
        _viewCounted = false;
      });
    } catch (e) {
      debugPrint('Error cleaning up controller: $e');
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

  void _handleViewCount() {
    if (_viewCounted) return;
    Duration? duration;
    bool isPlaying = false;

    if (_standardController != null) {
      duration = _standardController!.value.duration;
      isPlaying = _standardController!.value.isPlaying;
    } else if (_vrController != null) {
      duration = _vrController!.value.duration;
      isPlaying = _vrController!.value.isPlaying;
    }

    if (duration == null) return;
    _viewTimer?.cancel();
    final viewThreshold = duration < _viewCountThreshold
        ? Duration(milliseconds: (duration.inMilliseconds * 0.8).round())
        : _viewCountThreshold;

    _viewTimer = Timer(viewThreshold, () async {
      if (!mounted) return;
      if (isPlaying && !_viewCounted) {
        try {
          final visionProvider = Provider.of<VisionProvider>(context, listen: false);
          final success = await visionProvider.addView(widget.vision.pk);
          if (success) {
            setState(() => _viewCounted = true);
            debugPrint('View counted for vision ${widget.vision.pk}');
            
            // Also update the view count in the UI
            visionProvider.incrementViewCount(widget.vision.pk);
          }
        } catch (e) {
          debugPrint('Error counting view: $e');
        }
      }
    });
  }

  void _addVideoStateListeners() {
    if (_standardController != null) {
      _standardController!.addListener(_handleStandardVideoState);
    }

    if (_vrController != null) {
      _vrController!.addListener(_handleVRVideoState);
    }
  }

  // Separate handler methods for video state
  void _handleStandardVideoState() {
    if (!mounted) return;
    try {
      final controller = _standardController;
      if (controller == null) return;

      // Check if video has ended
      if (controller.value.position >= controller.value.duration &&
          !widget.vision.isInteractive &&
          !widget.vision.live) {
        // Reset to beginning and play again
        Future.microtask(() async {
          if (mounted && widget.isActive) {
            await controller.seekTo(Duration.zero);
            if (mounted && widget.isActive) {
              await controller.play();
            }
          }
        });
      }
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('Error handling standard video state: $e');
    }
  }

  void _handleVRVideoState() {
    if (!mounted) return;
    try {
      final controller = _vrController;
      if (controller == null) return;

      // Check if video has ended
      if (controller.value.position >= controller.value.duration &&
          !widget.vision.isInteractive &&
          !widget.vision.live) {
        // Reset to beginning and play again
        Future.microtask(() async {
          if (mounted && widget.isActive) {
            await controller.seekTo(Duration.zero);
            if (mounted && widget.isActive) {
              await controller.play();
            }
          }
        });
      }
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('Error handling VR video state: $e');
    }
  }

  void _initializeFadeAnimation() {
    _fadeController = AnimationController(
      duration: _controlsFadeDuration,
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(
      CurvedAnimation(
        parent: _fadeController,
        curve: Curves.easeOut,
      ),
    );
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
          // Implement disable reminder logic if needed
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

  void _handleHighlightsActive() {
    if (!AppState.isHighlightsActive.value) {
      _pauseVideo();
    } else {
      _playVideo();
    }
  }

  void _pauseVideo() {
    if (_standardController != null && _standardController!.value.isPlaying) {
      _standardController!.pause();
    }
    if (_vrController != null && _vrController!.value.isPlaying) {
      _vrController!.pause();
    }
  }

  void _playVideo() {
    if (!widget.isActive) return; // Don't play if not active
    
    if (_standardController != null && !_standardController!.value.isPlaying) {
      _standardController!.play();
    }
    if (_vrController != null && !_vrController!.value.isPlaying) {
      _vrController!.play();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _pauseVideo();
    } else if (state == AppLifecycleState.resumed) {
      _playVideo();
    }
  }

  void _initializeTipListener() {
    final vision = widget.vision;
    if (!vision.live) return;
    _chatService = LiveChatService();
    _chatService?.initializeChat(vision);
    _tipSubscription = _chatService?.getTipMessages().listen((messages) {
      if (messages.isNotEmpty && mounted) {
        setState(() {
          _tipQueue.addAll(messages);
        });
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
    _tipDismissTimer?.cancel();
    _tipDismissTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        setState(() => _currentTipMessage = null);
        Timer(const Duration(milliseconds: 500), _showNextTip);
      }
    });
  }

  void _dismissTipNotification() {
    _tipDismissTimer?.cancel();
    if (mounted) {
      setState(() => _currentTipMessage = null);
      Timer(const Duration(milliseconds: 500), _showNextTip);
    }
  }

  Future<void> _handleSendTip(Vision vision, String message, int amount) async {
    if (vision.creator == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Creator not found')),
      );
      return;
    }
    try {
      await Provider.of<PaymentsProvider>(context, listen: false).sendTip(
        amount: amount,
        creatorId: vision.creator!.pk,
        visionId: vision.pk,
        commentText: message,
      );
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('user_id');
      final username = prefs.getString('username');
      final profilePicUrl = prefs.getString('profile_pic_url');
      final isVerified = prefs.getBool('is_verified') ?? false;

      if (userId != null && username != null) {
        if (_chatService == null) {
          _chatService = LiveChatService();
          _chatService?.initializeChat(vision);
        }
        _chatService?.sendTipMessage(
          userId: userId,
          username: username,
          message: message,
          profilePicUrl: profilePicUrl ?? '',
          isVerified: isVerified,
          amount: amount.toDouble(),
        );
        debugPrint('Tip message sent to chat: $message, amount: $amount');
      }

      if (mounted) {
        debugPrint('WatchSingleVisionPage: Tip sent successfully, calling Navigator.pop(context)');
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Watch Vision Tip sent successfully!')),
        );
      }
    } catch (e) {
      debugPrint('WatchSingleVisionPage: Error sending tip: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send tip: ${e.toString()}')),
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
        onSendTip: (message, amount) async {
          await _handleSendTip(vision, message, amount);
        },
      ),
    );
  }

  void _recenterVRView() {
    _vrPlayerKey?.currentState?.recenterView();
  }

  void _toggleGyroscope() {
    final newState = _vrPlayerKey?.currentState?.toggleGyroscope();
    setState(() {});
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

  void _toggleFullscreen(bool fullscreen) {
    bool wasChatVisible = _isChatOverlayVisible;
    setState(() {
      _isFullscreen = fullscreen;
      if (fullscreen) {
        _isChatOverlayVisible = false;
      } else if (wasChatVisible) {
        _isChatOverlayVisible = true;
      }
    });
    
    // NEW: Propagate the change to the parent via callback.
    if (widget.onFullscreenChanged != null) {
      widget.onFullscreenChanged!(fullscreen);
    }

    if (fullscreen) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    }
  }

  @override
  void dispose() {
    // Cancel all timers first
    _inactivityTimer?.cancel();
    _watchTimer?.cancel();
    _viewTimer?.cancel();
    _tipDismissTimer?.cancel();
    _previewTimer?.cancel(); // Cancel preview timer
    
    // Cancel subscriptions
    _tipSubscription?.cancel();
    _viewerCountSubscription?.cancel();
    
    // Remove observers and listeners before cleanup
    WidgetsBinding.instance.removeObserver(this);
    AppState.isHighlightsActive.removeListener(_handleHighlightsActive);
    
    // Cleanup controllers without setState
    _cleanupControllersSafely();
    
    // Dispose animation controller last
    _fadeController.dispose();
    
    super.dispose();
  }

  Future<void> _cleanupControllersSafely() async {
    try {
      if (_standardController != null) {
        final controller = _standardController;
        _standardController = null; // Clear reference first
        controller?.removeListener(_handleStandardVideoState); // Remove listener first
        if (controller?.value.isPlaying ?? false) {
          await controller?.pause();
        }
        await controller?.dispose();
      }
      
      if (_vrController != null) {
        final controller = _vrController;
        _vrController = null; // Clear reference first
        controller?.removeListener(_handleVRVideoState); // Remove listener first
        if (controller?.value.isPlaying ?? false) {
          await controller?.pause();
        }
        await controller?.dispose();
      }

      // Don't call setState here since we're cleaning up
      _hasVideoError = false;
      _errorMessage = null;
      _viewCounted = false;
    } catch (e) {
      debugPrint('Error in safe controller cleanup: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // For interactive visions, display the interactive story page.
    if (widget.vision.isInteractive &&
        widget.vision.storyNodes != null &&
        widget.vision.storyNodes!.isNotEmpty) {
      return InteractiveVisionStoryPage(
        storyNodes: widget.vision.storyNodes!,
        aspectRatio: widget.vision.aspectRatio ?? '16:9',
        stereoMapping: widget.vision.stereoMapping ?? 'Mono',
        videoStyle: 'Fill',
        isTesting: widget.isTesting,
        isActive: widget.isActive,
      );
    }

    return OrientationBuilder(
      builder: (context, orientation) {
        return KeyboardDetection(
          controller: KeyboardDetectionController(
            onChanged: (value) => setState(() => keyboardState = value),
          ),
          child: Scaffold(
            body: Stack(
              children: [
                _buildVisionPage(),
                // Lock overlay when the preview ends
                if (_isPreviewMode && _showingPaymentOptions)
                  Container(
                    color: Colors.black.withOpacity(0.7),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.7),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.lock,
                              color: Colors.white,
                              size: 50,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Premium Content',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 32.0),
                            child: Text(
                              'Subscribe or purchase to watch the full video',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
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
                if (!widget.showControls) // Only show in highlights mode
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
                // Preview mode banner
                if (_isPreviewMode && !_showingPaymentOptions)
                  Positioned(
                    top: MediaQuery.of(context).padding.top,
                    left: 0,
                    right: 0,
                    child: Container(
                      color: Colors.black.withOpacity(0.7),
                      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                      child: const Text(
                        'Preview mode: 10 seconds',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildVisionPage() {
    final vision = widget.vision;
    final mediaFormat =
        _getMediaFormat(vision.aspectRatio ?? '', vision.stereoMapping ?? '');
    final bool isStandardVideo = mediaFormat == vr_player.MediaFormat.STANDARD;

    // Show error display
    if (_hasVideoError) {
      return VisionErrorDisplay(
        errorMessage: _errorMessage,
        onRetry: () {
          setState(() {
            _hasVideoError = false;
            _errorMessage = null;
          });
          _initializeVideoPlayer();
        },
        onClose: () {
          Navigator.pop(context);
        },
      );
    }

    // Show shimmer if video is not yet initialized.
    if ((isStandardVideo && (_standardController == null || !_standardController!.value.isInitialized)) ||
        (!isStandardVideo && (_vrController == null || !_vrController!.value.isInitialized))) {
      return const ShimmerHighlightScreen();
    }

    // Get the appropriate video widget.
    Widget videoWidget;
    if (isStandardVideo && _standardController != null) {
      videoWidget = StandardVideoPlayer(
        key: _standardPlayerKey,
        controller: _standardController!,
        onError: (error) {
          setState(() {
            _hasVideoError = true;
            _errorMessage = error.toString();
          });
        },
      );
    } else if (!isStandardVideo && _vrController != null) {
      videoWidget = VRVideoPlayer(
        key: _vrPlayerKey,
        controller: _vrController!,
        mediaFormat: mediaFormat,
        onError: (error) {
          setState(() {
            _hasVideoError = true;
            _errorMessage = error.toString();
          });
        },
        fullscreen: _isFullscreen,
      );
    } else {
      videoWidget = const SizedBox.shrink();
    }

    return GestureDetector(
      onTap: () {
        if (!widget.showControls) {
          // For highlight mode without controls
          if (_controlsVisible) {
            if (!vision.live) {
              if (isStandardVideo && _standardController != null) {
                setState(() {
                  if (_standardController!.value.isPlaying) {
                    _standardController!.pause();
                  } else {
                    _standardController!.play();
                  }
                });
              } else if (!isStandardVideo && _vrController != null) {
                setState(() {
                  if (_vrController!.value.isPlaying) {
                    _vrController!.pause();
                  } else {
                    _vrController!.play();
                  }
                });
              }
            } else {
              setState(() => _controlsVisible = false);
              _fadeController.forward();
            }
          } else {
            setState(() => _controlsVisible = true);
            _startInactivityTimer();
          }
        } else if (widget.showControls) {
          // For non-highlight mode with controls
          if (_controlsVisible) {
            // If controls are already visible, hide them immediately
            setState(() => _controlsVisible = false);
            _fadeController.forward();
          } else {
            // If controls are hidden, show them and start inactivity timer
            setState(() => _controlsVisible = true);
            _startInactivityTimer();
          }
        }
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          videoWidget,
          if (_isFullscreen)
            _buildFullscreenOverlay(vision, isStandardVideo,
                isStandardVideo ? _standardController : _vrController)
          else if (_controlsVisible)
            FadeTransition(
              opacity: _fadeAnimation,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Top bar
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 16,
                    left: 16,
                    right: 16,
                    child: _buildTopBar(vision),
                  ),
                  // Action buttons (info, share, poll, VR, etc.)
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
                          ? () => _recenterVRView()
                          : null,
                      onGyroscopeToggle: (vision.aspectRatio == 'VR180' ||
                              vision.aspectRatio == 'VR360')
                          ? () => _toggleGyroscope()
                          : null,
                      isGyroscopeEnabled: _vrPlayerKey?.currentState?.isGyroscopeEnabled,
                      onChatToggle: () {
                        _toggleChatOverlay();
                      },
                      isChatOverlayActive: _isChatOverlayVisible,
                    ),
                  ),
                  // Video controls (play/pause, close button) - Hide in preview mode
                  if (((_standardController != null) || (_vrController != null)) &&
                      !vision.live &&
                      widget.showControls &&
                      !_isPreviewMode) // Only hide video controls in preview mode
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Description directly above controls
                          if (!_isChatOverlayVisible && !widget.isCreator)
                            Padding(
                              padding: const EdgeInsets.only(left: 16, right: 48, bottom: 4),
                              child: VisionDescription(
                                vision: vision,
                                onTap: () => _showVisionDescriptionBottomSheet(vision),
                              ),
                            ),
                          // Modern, sleek controls without gradient background
                          Padding(
                            padding: EdgeInsets.only(
                              bottom: widget.isCreator ? MediaQuery.of(context).padding.bottom + 92 : MediaQuery.of(context).padding.bottom + 8,
                              top: 0, 
                              left: 16,
                              right: 16,
                            ),
                            child: widget.isCreator && _isSelectingRange
                                ? CreatorVisionControls(
                                    controller: isStandardVideo ? _standardController! : _vrController!,
                                    onClose: () => Navigator.pop(context),
                                    onPlayPause: () {
                                      if (isStandardVideo && _standardController != null) {
                                        setState(() {
                                          if (_standardController!.value.isPlaying) {
                                            _standardController!.pause();
                                          } else {
                                            _standardController!.play();
                                          }
                                        });
                                      } else if (!isStandardVideo && _vrController != null) {
                                        setState(() {
                                          if (_vrController!.value.isPlaying) {
                                            _vrController!.pause();
                                          } else {
                                            _vrController!.play();
                                          }
                                        });
                                      }
                                    },
                                    onRangeSelected: (start, end) {
                                      setState(() {
                                        _startTime = start;
                                        _endTime = end;
                                      });
                                    },
                                    initialRange: RangeValues(
                                      _startTime.inSeconds.toDouble(),
                                      _endTime.inSeconds.toDouble(),
                                    ),
                                  )
                                : VisionControls(
                                    controller: isStandardVideo ? _standardController! : _vrController!,
                                    onClose: () => Navigator.pop(context),
                                    isLive: vision.live,
                                    onPlayPause: () {
                                      if (isStandardVideo && _standardController != null) {
                                        setState(() {
                                          if (_standardController!.value.isPlaying) {
                                            _standardController!.pause();
                                          } else {
                                            _standardController!.play();
                                          }
                                        });
                                      } else if (!isStandardVideo && _vrController != null) {
                                        setState(() {
                                          if (_vrController!.value.isPlaying) {
                                            _vrController!.pause();
                                          } else {
                                            _vrController!.play();
                                          }
                                        });
                                      }
                                    },
                                    onSeek: (position) {
                                      if (isStandardVideo && _standardController != null) {
                                        _standardController!.seekTo(position);
                                      } else if (!isStandardVideo && _vrController != null) {
                                        _vrController!.seekTo(position);
                                      }
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  // Creator controls
                  if (widget.isCreator && !vision.isHighlight)
                    Positioned(
                      left: 8,
                      right: 8,
                      bottom: 56,
                      child: Row(
                        children: [
                          if (!_isSelectingRange) ...[
                            // Normal mode buttons
                            Expanded(
                              child: GenericButton(
                                height: 56,
                                color: const Color(0xFF9DC45A),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.movie, color: Colors.white, size: 16),
                                    SizedBox(width: 8),
                                    Text(
                                      'Create Highlight',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                action: () {
                                  setState(() {
                                    _isSelectingRange = true;
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: GenericButton(
                                height: 56,
                                color: const Color(0xFF8BA2B9),
                                action: () {
                                  showMenu(
                                    context: context,
                                    position: RelativeRect.fromLTRB(
                                      MediaQuery.of(context).size.width - 200,
                                      MediaQuery.of(context).size.height - 200,
                                      MediaQuery.of(context).size.width - 16,
                                      MediaQuery.of(context).size.height - 32,
                                    ),
                                    items: <PopupMenuEntry<String>>[
                                      const PopupMenuItem<String>(
                                        value: 'Premium Only',
                                        child: Text('Premium Only'),
                                      ),
                                      const PopupMenuItem<String>(
                                        value: 'Free for All',
                                        child: Text('Free for All'),
                                      ),
                                    ],
                                  ).then((String? value) {
                                    if (value != null) {
                                      setState(() {
                                        _selectedAccess = value;
                                      });
                                    }
                                  });
                                },
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      _selectedAccess,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const Icon(Icons.keyboard_arrow_down, color: Colors.white),
                                  ],
                                ),
                              ),
                            ),
                          ] else ...[
                            // Range selection mode buttons
                            Expanded(
                              child: GenericButton(
                                height: 56,
                                color: Colors.grey,
                                child: const Text(
                                  'Cancel',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                action: () {
                                  setState(() {
                                    _isSelectingRange = false;
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: GenericButton(
                                height: 56,
                                color: const Color(0xFF9DC45A),
                                child: _isCreatingHighlight 
                                  ? const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text(
                                      'Upload',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                action: () async {
                                  if (_isCreatingHighlight) return;
                                  
                                  setState(() {
                                    _isCreatingHighlight = true;
                                  });
                                  
                                  try {
                                    final result = await Provider.of<VisionProvider>(context, listen: false)
                                        .createHighlight(
                                      vision.pk,
                                      _startTime,
                                      _endTime,
                                      _selectedAccess.toLowerCase().replaceAll(' ', '_'),
                                    );

                                    if (result.containsKey('error')) {
                                      if (mounted) {
                                        showDialog(
                                          context: context,
                                          builder: (context) => AlertDialog(
                                            title: const Text('Error'),
                                            content: Text(result['message'] ?? 'Failed to create highlight'),
                                            actions: [
                                              TextButton(
                                                onPressed: () => Navigator.pop(context),
                                                child: const Text('OK'),
                                              ),
                                            ],
                                          ),
                                        );
                                      }
                                    } else {
                                      if (mounted) {
                                        setState(() {
                                          _isSelectingRange = false;
                                        });
                                        showDialog(
                                          context: context,
                                          builder: (context) => AlertDialog(
                                            title: const Text('Success'),
                                            content: const Text('Highlight creation started. Check encoding status in your profile.'),
                                            actions: [
                                              TextButton(
                                                onPressed: () => Navigator.pop(context),
                                                child: const Text('OK'),
                                              ),
                                            ],
                                          ),
                                        );
                                      }
                                    }
                                  } catch (e) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Error creating highlight: $e')),
                                      );
                                    }
                                  } finally {
                                    if (mounted) {
                                      setState(() {
                                        _isCreatingHighlight = false;
                                      });
                                    }
                                  }
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  // Show a pause icon for highlight mode when the video is paused.
                  if (!widget.showControls && !vision.live && _isCurrentVideoPaused())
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
                  if (vision.live && _isChatOverlayVisible)
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: ChatModal(
                        vision: vision,
                        isOverlay: true,
                        onTipPressed: () => _showTipBottomSheet(vision),
                      ),
                    ),
                  // Preview mode - Add simple play/close controls
                  if (_isPreviewMode && _controlsVisible)
                    Positioned(
                      bottom: 20,
                      right: 20,
                      child: FloatingActionButton(
                        mini: true,
                        backgroundColor: Colors.black.withOpacity(0.7),
                        child: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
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
                  ? CachedNetworkImageProvider(vision.creator!.profilePicUrl!)
                  : null,
              child: vision.creator?.profilePicUrl == null
                  ? Text(
                      vision.creator?.username?.substring(0, 1).toUpperCase() ?? '',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    )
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
        if (widget.showControls)
          Row(
            children: [
              if (!_isFullscreen && !_isSelectingRange)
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

  Widget _buildFullscreenOverlay(
      Vision vision, bool isStandardVideo, dynamic controller) {
    final bool isVRVideo = vision.aspectRatio == 'VR180' || vision.aspectRatio == 'VR360';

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
                // VR controls at top left - only show for VR videos
                if (isVRVideo) Positioned(
                  top: MediaQuery.of(context).padding.top + 16,
                  left: 16,
                  child: Row(
                    children: [
                      SquareIconTextButton(
                        icon: Icon(
                          _vrPlayerKey?.currentState?.isGyroscopeEnabled == true 
                              ? Icons.screen_rotation 
                              : Icons.screen_rotation_outlined,
                          color: Colors.white,
                          size: 24,
                        ),
                        text: _vrPlayerKey?.currentState?.isGyroscopeEnabled == true 
                              ? 'Gyro On' 
                              : 'Gyro Off',
                        onPressed: () => _toggleGyroscope(),
                        size: 60,
                        color: _vrPlayerKey?.currentState?.isGyroscopeEnabled == true 
                              ? Theme.of(context).primaryColor.withOpacity(0.2)
                              : null,
                      ),
                      const SizedBox(width: 16),
                      SquareIconTextButton(
                        icon: const Icon(Icons.center_focus_strong, color: Colors.white, size: 24),
                        text: 'Recenter',
                        onPressed: () => _recenterVRView(),
                        size: 60,
                      ),
                    ],
                  ),
                ),

                // Exit fullscreen button at top right - always show
                Positioned(
                  top: MediaQuery.of(context).padding.top + 16,
                  right: 16,
                  child: IconButton(
                    icon: const Icon(Icons.fullscreen_exit, color: Colors.white, size: 30),
                    onPressed: () => _toggleFullscreen(false),
                  ),
                ),

                // For non-live content, show VisionControls at the bottom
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
                        if (controller != null) {
                          setState(() {
                            if (controller.value.isPlaying) {
                              controller.pause();
                            } else {
                              controller.play();
                            }
                          });
                        }
                      },
                      onSeek: (position) {
                        if (controller != null) {
                          controller.seekTo(position);
                        }
                      },
                      showFullscreenButton: isStandardVideo, // Only show enter fullscreen button for standard videos
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  bool _isCurrentVideoPaused() {
    if (_standardController != null && _standardController!.value.isInitialized) {
      return !_standardController!.value.isPlaying;
    } else if (_vrController != null && _vrController!.value.isInitialized) {
      return !_vrController!.value.isPlaying;
    }
    return false;
  }

  void _showVisionDescriptionBottomSheet(Vision vision) {
    debugPrint('Opening vision description bottom sheet for vision ${vision.pk}');
    debugPrint('Vision interests: ${vision.interests}');
    debugPrint('Vision data: ${vision.toString()}');
    debugPrint('Vision raw data: ${vision.toJson()}');
    debugPrint('Vision interests type: ${vision.interests?.runtimeType}');
    debugPrint('Vision interests length: ${vision.interests?.length}');
    debugPrint('Vision interests empty check: ${vision.interests?.isEmpty}');
    debugPrint('Vision interests null check: ${vision.interests == null}');
    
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
          Navigator.pop(context);
          _showTipBottomSheet(vision);
        },
        interests: vision.interests,
      ),
    );
  }

  void _showShareBottomSheet() {
    final vision = widget.vision;
    final controller = _standardController ?? _vrController;
    final playerKey = _standardController != null ? _standardPlayerKey : _vrPlayerKey;
    if (playerKey == null) {
      debugPrint('Warning: No player key found');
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
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const ConnectVRScreen(),
            ),
          );
        },
        onView180360: () {
          Navigator.pop(context);
        },
      ),
    );
  }

  double _getVideoProgress() {
    if (_standardController != null && _standardController!.value.duration.inMilliseconds > 0) {
      return _standardController!.value.position.inMilliseconds / 
             _standardController!.value.duration.inMilliseconds;
    } else if (_vrController != null && _vrController!.value.duration.inMilliseconds > 0) {
      return _vrController!.value.position.inMilliseconds / 
             _vrController!.value.duration.inMilliseconds;
    }
    return 0.0;
  }

  // Add this method to show payment options when the preview ends
  void _showPaymentOptions() {
    if (_showingPaymentOptions) return;
    
    setState(() {
      _showingPaymentOptions = true;
    });
    
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return WillPopScope(
          onWillPop: () async => false, // Prevent back button
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Premium Content',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your preview has ended. Subscribe or purchase to continue watching.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 20),
                
                // Subscribe button (always show)
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _showSubscriptionBottomSheet(widget.vision);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    minimumSize: const Size(double.infinity, 50),
                  ),
                  child: const Text('Subscribe to Premium'),
                ),
                
                // PPV option (only if ppvPrice > 0)
                if (widget.vision.ppvPrice != null && widget.vision.ppvPrice! > 0) ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _showPurchasePayPerViewBottomSheet(widget.vision);
                    },
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Theme.of(context).colorScheme.primary),
                      minimumSize: const Size(double.infinity, 50),
                    ),
                    child: Text('Pay ${widget.vision.ppvPrice!.toInt()} credits to view'),
                  ),
                ],
                
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context); // Close sheet
                  },
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
  
  void _showSubscriptionBottomSheet(Vision vision) {
    if (vision.creator == null) return;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SubscriptionBottomSheet(
        creditCost: 100, // You should get this from the creator or some configuration
        creatorId: vision.creator!.pk,
      ),
    ).then((value) {
      if (value == true) {
        // Subscription was successful, update the vision's lock status
        setState(() {
          widget.vision.isLocked = false;
          _isPreviewMode = false;
          _showingPaymentOptions = false;
        });
        // Resume playback
        _playVideo();
      }
    });
  }
  
  void _showPurchasePayPerViewBottomSheet(Vision vision) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PurchasePayPerViewBottomSheet(
        vision: vision,
      ),
    ).then((value) {
      if (value == true) {
        // Purchase was successful, update the vision's lock status
        setState(() {
          widget.vision.isLocked = false;
          _isPreviewMode = false;
          _showingPaymentOptions = false;
        });
        // Resume playback
        _playVideo();
      }
    });
  }
} 