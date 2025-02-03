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
import 'package:pov/widgets/bottomsheets/share_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/tip_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/visiondescription_bottomsheet.dart';
import 'package:pov/widgets/bottomsheets/vrsupported_bottomsheet.dart';
import 'package:pov/widgets/buttons/GenericButton.dart';
import 'package:pov/widgets/chat/chat_overlay.dart';
import 'package:pov/widgets/comments/CommentModal.dart';
import 'package:pov/widgets/dialogs/poll_results_dialog.dart';
import 'package:pov/widgets/visions/vision_action_buttons.dart';
import 'package:pov/widgets/visions/vision_controls.dart';
import 'package:pov/widgets/visions/vision_description.dart';
import 'package:pov/widgets/visions/vision_error_display.dart';
import 'package:provider/provider.dart';
import 'package:video_player_extra/video_player.dart';
import 'package:pov/widgets/chat/chat_modal.dart';
import 'package:pov/widgets/tips/tip_notification.dart';
import 'package:pov/models/chat_message.dart';
import 'package:pov/services/live_chat_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:collection';
import 'package:pov/widgets/visions/creator_vision_controls.dart';

/// A screen that displays and controls the playback of Vision content.
///
/// This screen supports:
/// - VR content playback
/// - Gyroscope-based camera rotation
/// - Swipe navigation between multiple visions
/// - Live chat for live visions
/// - Video controls and progress tracking
/// - Social interactions (likes, comments, shares)
class CreatorWatchPovScreen extends StatefulWidget {
  final List<Vision>? visions;
  final Vision? singleVision;
  final bool enableRecommendations;
  final bool enableChat;
  final bool isTesting;

  const CreatorWatchPovScreen({
    super.key,
    this.visions,
    this.singleVision,
    this.enableRecommendations = true,
    this.enableChat = false,
    this.isTesting = false,
  });

  @override
  _CreatowWatchPovScreenState createState() => _CreatowWatchPovScreenState();
}

class _CreatowWatchPovScreenState extends State<CreatorWatchPovScreen>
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

  // Add tip state
  ChatMessage? _currentTipMessage;
  StreamSubscription<List<ChatMessage>>? _tipSubscription;
  Timer? _tipDismissTimer;
  LiveChatService? _chatService;
  final Queue<ChatMessage> _tipQueue = Queue<ChatMessage>();
  bool _isShowingTip = false;

  // Add VR player reference
  final Map<int, GlobalKey<VRVideoPlayerState>> _vrPlayerKeys = {};

  // Add these new variables
  Duration _startTime = const Duration(seconds: 15);
  Duration _endTime = const Duration(seconds: 30);
  String _selectedAccess = 'Premium Only';
  bool _isSelectingRange = false;
  bool _isCreatingHighlight = false;

  @override
  void initState() {
    super.initState();
    
    // Initialize animation controller first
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

    // Initialize VR player key for current index
    _vrPlayerKeys[_currentIndex] = GlobalKey<VRVideoPlayerState>();
    
    try {
      _initializeBasics();
      _initializeTipListener();
    } catch (e) {
      debugPrint('Error in initState: $e');
      _initError = e.toString();
    }
  }

  void _initializeBasics() {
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
      debugPrint('Initialized with single vision: ${widget.singleVision!.title}');
    } else if (widget.visions != null && widget.visions!.isNotEmpty) {
      _visionList = List.from(widget.visions!);
      debugPrint('Initialized with vision list: ${_visionList.length} visions');
    } else {
      debugPrint('No vision provided to play');
      _visionList = [];
      throw Exception('No vision provided to play.');
    }
  }

  Future<void> _initializeVideoPlayer(int index) async {
    if (index >= _visionList.length) return;

    // Skip initialization for interactive visions as they are handled by InteractiveVisionStoryPage
    if (_visionList[index].isInteractive &&
        _visionList[index].storyNodes != null &&
        _visionList[index].storyNodes!.isNotEmpty) {
      return;
    }

    // Cleanup any existing controller first
    await _cleanupControllerAtIndex(index);

    try {
      final vision = _visionList[index];
      debugPrint('Vision URL: ${vision.url}');
      debugPrint('Vision thumbnail: ${vision.thumbnail}');

      if (vision.url.isEmpty) {
        throw Exception('Video URL is empty');
      }

      // Add delay between initializations to prevent resource conflicts
      await Future.delayed(const Duration(milliseconds: 100));

      final controller = VideoPlayerController.network(
        vision.url,
        videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: true,
          mediaFormat: _getMediaFormat(
              vision.aspectRatio ?? '', vision.stereoMapping ?? ''),
        ),
      );

      // Set up error listeners before initialization
      controller.addListener(() {
        if (controller.value.hasError && mounted) {
          setState(() {
            _hasVideoError[index] = true;
            _errorMessages[index] = 'Video playback error occurred';
          });
        }
      });

      // Initialize with timeout
      await controller.initialize().timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('Video initialization timed out');
        },
      );

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controllers[index] = controller;
        _hasVideoError[index] = false;
        _errorMessages[index] = null;

        if (index == _currentIndex) {
          controller.play();
          _handleViewCount(index);
        }
      });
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
      final controller = _controllers[index];
      if (controller != null) {
        // Cancel any pending operations
        await controller.pause();

        // Remove listeners before disposal
        controller.removeListener(() {});

        // Ensure disposal happens
        await controller.dispose();

        if (mounted) {
          setState(() {
            _controllers.remove(index);
            _viewTimers[index]?.cancel();
            _viewTimers.remove(index);
          });
        }
      }
    } catch (e) {
      debugPrint('Error cleaning up controller at index $index: $e');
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
          final success =
              await Provider.of<VisionProvider>(context, listen: false)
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

    // Wait for the widget to be properly mounted
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final scaffoldMessenger = ScaffoldMessenger.of(context);
      scaffoldMessenger.clearSnackBars();
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.only(
            bottom: MediaQuery.of(context).size.height - 100,
            left: 20,
            right: 20,
          ),
          action: SnackBarAction(
            label: 'Dismiss',
            textColor: Colors.white,
            onPressed: () {
              scaffoldMessenger.hideCurrentSnackBar();
            },
          ),
        ),
      );
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _cleanupResources();
    _tipSubscription?.cancel();
    _tipDismissTimer?.cancel();
    _chatService?.dispose();
    _tipQueue.clear();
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
    debugPrint('Opening vision description bottom sheet for vision ${vision.pk}');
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
        onTip: () {
          debugPrint('Tip button pressed in description sheet for vision ${vision.pk}');
          Navigator.pop(context); // Close description sheet
          _showTipBottomSheet(vision);
        },
      ),
    );
  }

  void _showShareBottomSheet() {
    final vision = _visionList[_currentIndex];
    showModalBottomSheet(
      context: context,
      builder: (context) => ShareBottomSheet(
        videoUrl: vision.url,
        parentContext: context,
        vision: vision,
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
          showBanOption: true,
          onTipPressed: () {
            debugPrint('Tip button pressed in chat modal for vision ${vision.pk}');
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
            debugPrint('Tip button pressed in comment modal for vision ${vision.pk}');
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

  Future<void> _handleSendTip(Vision vision, String message, double amount) async {
    if (vision.creator == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Creator not found')),
      );
      return;
    }

    try {
      // Send tip through payments provider
      await Provider.of<PaymentsProvider>(context, listen: false)
          .sendTip(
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
          const SnackBar(content: Text('Watch Vision Tip sent successfully!')),
        );
      }
    } catch (e) {
      debugPrint('Error sending tip: $e');
      if (context.mounted) {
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

  // Add this method to handle range selection
  void _handleRangeSelection(Duration start, Duration end) {
    setState(() {
      _startTime = start;
      _endTime = end;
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
            body: Stack(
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
                if (widget.enableChat)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: () {
                        final vision = _visionList[_currentIndex];
                        if (vision.live) {
                          _showChatModal(vision);
                        } else {
                          _showCommentModal(vision);
                        }
                      },
                      child: Container(
                        color: Colors.transparent,
                        height: 50,
                        child: Center(
                          child: Text(
                            _visionList[_currentIndex].live ? 'Open Chat' : 'Open Comments',
                            style: const TextStyle(color: Colors.white),
                          ),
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
              key: _vrPlayerKeys[index],
              controller: controller,
              mediaFormat: _getMediaFormat(
                vision.aspectRatio ?? '',
                vision.stereoMapping ?? '',
              ),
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

                  // Action buttons
                  Positioned(
                    top: MediaQuery.of(context).size.height * 0.15,
                    left: 0,
                    right: 0,
                    child: VisionActionButtons(
                      vision: vision,
                      isTesting: widget.isTesting,
                      onInfoPressed: () => _showVisionDescriptionBottomSheet(vision),
                      onSharePressed: _showShareBottomSheet,
                      onPollPressed: _showPollResultsDialog,
                      onVRPressed: () => _showVRSupportedBottomSheet(),
                      onRecenterPressed: (vision.aspectRatio == 'VR180' || vision.aspectRatio == 'VR360') 
                        ? () => _recenterVRView(_currentIndex)
                        : null,
                      onGyroscopeToggle: (vision.aspectRatio == 'VR180' || vision.aspectRatio == 'VR360')
                        ? () => _toggleGyroscope(_currentIndex)
                        : null,
                      isGyroscopeEnabled: _vrPlayerKeys[_currentIndex]?.currentState?.isGyroscopeEnabled,
                    ),
                  ),

                  // Video controls
                  if (controller != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: MediaQuery.of(context).size.height * 0.15,
                      child: _isSelectingRange 
                        ? CreatorVisionControls(
                            controller: controller,
                            onClose: () => Navigator.pop(context),
                            onPlayPause: () {
                              setState(() {
                                if (controller.value.isPlaying) {
                                  controller.pause();
                                } else {
                                  controller.play();
                                }
                              });
                            },
                            onRangeSelected: _handleRangeSelection,
                            initialRange: RangeValues(
                              _startTime.inSeconds.toDouble(),
                              _endTime.inSeconds.toDouble()
                            ),
                          )
                        : VisionControls(
                            controller: controller,
                            onClose: () => Navigator.pop(context),
                            isLive: false,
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
                                
                                final vision = _visionList[_currentIndex];
                                final visionProvider = Provider.of<VisionProvider>(context, listen: false);
                                
                                try {
                                  final result = await visionProvider.createHighlight(
                                    vision.pk,
                                    _startTime,
                                    _endTime,
                                    _selectedAccess.toLowerCase().replaceAll(' ', '_'),
                                  );

                                  if (result.containsKey('error')) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(result['message'] ?? 'Failed to create highlight')),
                                      );
                                    }
                                  } else {
                                    if (mounted) {
                                      setState(() {
                                        _isSelectingRange = false;
                                      });
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Highlight creation started. Check encoding status in your profile.')),
                                      );
                                      Navigator.pop(context);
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

                  // Chat input (if enabled and live)
                  if (widget.enableChat && vision.live)
                    IconButton(
                      icon: const Icon(Icons.chat_bubble_outline, color: Colors.white),
                      onPressed: () => _showChatModal(vision),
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

  void _onPageChanged(int index) async {
    if (!mounted) return;

    // Cancel current view timer
    _viewTimers[_currentIndex]?.cancel();

    // Pause all videos first (skip for interactive visions)
    if (!_visionList[_currentIndex].isInteractive) {
      _pauseAllVideos();
    }

    final previousIndex = _currentIndex;
    final isScrollingBack = index < previousIndex;

    setState(() {
      _currentIndex = index;
    });

    // Cleanup distant controllers before initializing new ones
    await _cleanupDistantControllers(index);

    // Initialize current video if needed (skip for interactive visions)
    final currentVision = _visionList[index];
    if (!currentVision.isInteractive) {
      if (!_controllers.containsKey(index)) {
        await _initializeVideoPlayer(index);
      } else {
        final controller = _controllers[index];
        if (controller != null) {
          await controller.seekTo(Duration.zero);
          await controller.play();
          _handleViewCount(index);
        }
      }
    }

    // Preload adjacent video (skip for interactive visions)
    final nextIndex = isScrollingBack ? index - 1 : index + 1;
    if (nextIndex >= 0 &&
        nextIndex < _visionList.length &&
        !_controllers.containsKey(nextIndex) &&
        !_visionList[nextIndex].isInteractive) {
      await _initializeVideoPlayer(nextIndex);
    }

    // Load more recommendations if needed
    if (!isScrollingBack && index >= _visionList.length - 2) {
      _loadMoreRecommendations();
    }

    // Add VR player key for new index
    if (!_vrPlayerKeys.containsKey(index)) {
      _vrPlayerKeys[index] = GlobalKey<VRVideoPlayerState>();
    }
  }

  Future<void> _cleanupDistantControllers(int currentIndex) async {
    final indicesToCleanup = _controllers.keys
        .where((index) => (index - currentIndex).abs() > _maxLoadedVideos)
        .toList();

    for (var index in indicesToCleanup) {
      await _cleanupControllerAtIndex(index);
    }
  }
}
