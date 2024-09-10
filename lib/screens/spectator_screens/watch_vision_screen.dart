import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:keyboard_detection/keyboard_detection.dart';
import 'package:pov/widgets/bottomsheets/visiondescription_bottomsheet.dart';
import 'package:pov/widgets/buttons/SquaredIconTextButton.dart';
import 'package:pov/widgets/creator/CreatorWidget.dart';
import 'package:video_player_extra/video_player.dart';
import 'package:sensors_plus/sensors_plus.dart';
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

  const WatchVisionScreen({
    Key? key,
    this.visions,
    this.singleVision,
    this.enableRecommendations = true,
  }) : super(key: key);

  @override
  _WatchVisionScreenState createState() => _WatchVisionScreenState();
}

class _WatchVisionScreenState extends State<WatchVisionScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final VideoPlayerController _controller;
  late final PageController _pageController;
  late List<Vision> _visionList;
  int _currentIndex = 0;
  double _cameraYaw = 0.0;
  double _cameraPitch = 0.0;
  double _initialGyroscopeYaw = 0.0;
  double _initialGyroscopePitch = 0.0;
  bool _isGyroscopeInitialized = false;
  StreamSubscription<GyroscopeEvent>? _gyroscopeSubscription;
  bool _isSwipingPage = false;
  Timer? _inactivityTimer;
  bool _controlsVisible = true;
  int _watchingHours = 0;
  Timer? _watchTimer;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  KeyboardState keyboardState = KeyboardState.hidden;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeVisionList();
    _initializePageController();
    _initializeVideoPlayer();
    _initializeGyroscope();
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

  void _initializeVideoPlayer() {
    if (_visionList.isNotEmpty) {
      try {
        _controller = VideoPlayerController.network(_visionList[0].url,
            videoPlayerOptions: VideoPlayerOptions(
                mixWithOthers: true, mediaFormat: MediaFormat.VR2D360))
          ..initialize().then((_) {
            setState(() {});
            _controller.play();
          }).catchError((error) {
            print('Error initializing video: $error');
            // Show error message to user
          });
      } catch (e) {
        print('Exception during video initialization: $e');
        // Show error message to user
      }
    }
  }

  /// Initializes the gyroscope for camera rotation in VR content.
  ///
  /// This method sets up a listener for gyroscope events and updates
  /// the camera rotation accordingly.
  void _initializeGyroscope() {
    _gyroscopeSubscription = gyroscopeEvents.listen((GyroscopeEvent event) {
      if (!_isGyroscopeInitialized) {
        _initialGyroscopeYaw = event.y;
        _initialGyroscopePitch = event.x;
        _isGyroscopeInitialized = true;
      } else if (!_isSwipingPage) {
        setState(() {
          _cameraYaw += (event.y - _initialGyroscopeYaw) * 0.1;
          _cameraPitch += (event.x - _initialGyroscopePitch) * 0.1;
          _cameraPitch = max(-45, min(45, _cameraPitch));
          _controller.setCameraRotation(0.0, _cameraPitch, _cameraYaw);
        });
      }
    });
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
      _fadeController.reverse();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    _pageController.dispose();
    _gyroscopeSubscription?.cancel();
    _inactivityTimer?.cancel();
    _watchTimer?.cancel();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _controller.pause();
    } else if (state == AppLifecycleState.resumed) {
      _controller.play();
    }
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentIndex = index;
      _controller.dispose();
      _controller = VideoPlayerController.network(_visionList[index].url)
        ..initialize().then((_) {
          setState(() {});
          _controller.play();
        });
    });
    _checkVRSupport(_visionList[index]);
    _loadMoreRecommendations();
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

  void _loadMoreRecommendations() async {
    if (widget.enableRecommendations &&
        _currentIndex == _visionList.length - 1) {
      // Implement API call to fetch more recommendations
      List<Vision> newRecommendations = await fetchRecommendations();
      setState(() {
        _visionList.addAll(newRecommendations);
      });
    }
  }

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
                controller: _pageController,
                itemCount: _visionList.length,
                onPageChanged: _onPageChanged,
                itemBuilder: (context, index) {
                  return _buildVisionPage(_visionList[index]);
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildVisionPage(Vision vision) {
    return Stack(
      fit: StackFit.expand,
      children: [
        _buildVideoPlayer(vision),
        Positioned(
          top: 16, // Add margin above
          left: 0,
          right: 0,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: _buildTopControls(vision),
          ),
        ),
        Positioned(
          right: 16,
          bottom: 224,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: _buildRightButtons(vision),
          ),
        ),
        Positioned(
          left: 16,
          bottom: 224,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: _buildLeftButtons(vision),
          ),
        ),
        Positioned(
            left: 0,
            right: 0,
            bottom: 16,
            child: Stack(
              children: [
                if (!vision.live)
                  keyboardState == KeyboardState.visible
                      ? _buildLiveChatTextField()
                      : FadeTransition(
                          opacity: _fadeAnimation,
                          child: _buildLiveChatTextField(),
                        )
                else
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: _buildOverlayControls(vision),
                  ),
              ],
            )),
      ],
    );
  }

  Widget _buildLiveChatTextField() {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        constraints: BoxConstraints(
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
              margin: EdgeInsets.only(left: 8, bottom: 4),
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

  Widget _buildVideoPlayer(Vision vision) {
    return GestureDetector(
      onTap: _showControls,
      onPanUpdate: (details) {
        if (!_isSwipingPage) {
          double touchX = details.delta.dx;
          double touchY = details.delta.dy;
          setState(() {
            _cameraYaw -= touchX * 0.1;
            _cameraPitch += touchY * 0.1;
            _cameraPitch = max(-45, min(45, _cameraPitch));
            _controller.setCameraRotation(0.0, _cameraPitch, _cameraYaw);
          });
        }
      },
      // onHorizontalDragStart: (_) {
      //   _isSwipingPage = true;
      // },
      onHorizontalDragEnd: (details) {
        _isSwipingPage = false;
        if (details.primaryVelocity!.abs() > 1000) {
          if (details.primaryVelocity! > 0) {
            _pageController.previousPage(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          } else {
            _pageController.nextPage(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        }
      },
      child: VideoPlayer(_controller),
    );
  }

  Widget _buildOverlayControls(Vision vision) {
    return Container(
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
            _buildCenterControls(),
            _buildProgressBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterControls() {
    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            icon: const Icon(Icons.replay_10, color: Colors.white, size: 40),
            onPressed: () => _controller.seekTo(
                _controller.value.position - const Duration(seconds: 10)),
          ),
          IconButton(
            icon: Icon(
                _controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
                color: Colors.white,
                size: 60),
            onPressed: () {
              setState(() {
                _controller.value.isPlaying
                    ? _controller.pause()
                    : _controller.play();
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.forward_10, color: Colors.white, size: 40),
            onPressed: () => _controller.seekTo(
                _controller.value.position + const Duration(seconds: 10)),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    return ValueListenableBuilder(
      valueListenable: _controller,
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
                  _controller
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

  Future<List<Vision>> fetchRecommendations() async {
    // TODO: Implement actual API call to fetch recommendations
    // This is a placeholder implementation
    await Future.delayed(
        const Duration(seconds: 2)); // Simulating network delay
    return List.generate(
      5,
      (index) => Vision(
        pk: 1000 + index,
        title: 'Recommended Vision ${index + 1}',
        thumbnail: 'https://example.com/thumbnail${index + 1}.jpg',
        description: 'This is a recommended vision',
        views: 1000,
        url: 'https://example.com/video${index + 1}.mp4',
        createdAt: DateTime.now(),
      ),
    );
  }
}
