import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/themes/constants.dart';
import 'package:pov/widgets/bottomsheets/sendinvite_bottomsheet.dart';
import 'package:pov/widgets/dialogs/create_poll_dialog.dart';
import 'package:pov/widgets/dialogs/poll_results_dialog.dart';
import 'package:pov/widgets/hashtag/HashtagSection.dart';
import 'package:provider/provider.dart';
import 'package:apivideo_live_stream/apivideo_live_stream.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/poll.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/providers/PaymentsProvider.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/widgets/buttons/SquaredIconTextButton.dart';
import 'package:pov/widgets/creator/creator_info_item.dart';
import 'package:pov/widgets/form/UploadImageItem.dart';
import 'package:haishin_kit/rtmp_connection.dart';
import 'package:haishin_kit/rtmp_stream.dart';
import 'package:haishin_kit/stream_view_texture.dart';
import 'package:pov/widgets/chat/chat_modal.dart';
import 'package:pov/widgets/bottomsheets/tip_bottomsheet.dart';
import 'package:pov/services/live_chat_service.dart';
import 'package:video_player/video_player.dart';
import 'package:video_player/video_player.dart' as standard_player;
import 'package:video_player_extra/video_player.dart' as vr_player;
import 'package:pov/utils/vr_video_player.dart';
import 'package:pov/utils/standard_video_player.dart';
import 'package:pov/providers/EventProvider.dart';

class CreatorPOVScreen extends StatefulWidget {
  final Vision? vision;
  final int? eventId;
  final bool isEvent;
  const CreatorPOVScreen({super.key, this.vision, this.eventId, this.isEvent = false});

  @override
  _CreatorPOVScreenState createState() => _CreatorPOVScreenState();
}

class _CreatorPOVScreenState extends State<CreatorPOVScreen> {
  late ApiVideoLiveStreamController _controller;
  standard_player.VideoPlayerController? _standardController;
  vr_player.VideoPlayerController? _vrController;
  GlobalKey? _standardPlayerKey;
  GlobalKey<VRVideoPlayerState>? _vrPlayerKey;
  Timer? _streamCheckTimer;
  bool _isStreaming = false;
  bool _isLoading = false;
  bool _isStreamLoading = false;
  bool _isExternalStreamActive = false;
  bool _isMuted = false;
  bool _isInvitePending = false;
  bool _isPollActive = false;
  bool _isCameraVisible = true;
  bool _isChatOverlayVisible = false;
  String _selectedCameraType = 'phone';
  String _selectedAspectRatio = '16:9';
  String _selectedStereoMapping = 'Normal';
  String _selectedQuality = '4K';
  String _selectedAccessType = 'free';

  String _streamName = '';
  String rtmpLink = '';
  String rtmpStreamKey = 'testing123';
  String _description = '';
  List<String> _interests = [];
  File? _thumbnail;
  Poll? _currentPoll;

  int _pollTimeRemainingSeconds = 0;
  Timer? _pollTimer;
  StreamSubscription<Poll>? _pollSubscription;
  Vision? _currentVision;
  Creator? _invitedCreator;

  // Add viewer count state
  int _viewerCount = 0;
  StreamSubscription<int>? _viewerCountSubscription;
  LiveChatService? _liveChatService;

  String FILE_HOST = 'https://visions.pov-reality.com/';

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _standardPlayerKey = GlobalKey();
    _vrPlayerKey = GlobalKey<VRVideoPlayerState>();
    
    // Initialize phone controller by default
    _initializePhoneController();
    
    if (widget.isEvent) {
      // In event mode, always skip the stream details dialog.
      _currentVision = widget.vision;
      _selectedCameraType = _currentVision?.cameraType ?? 'phone';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _activateEventLivestreamAndInit();
      });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final visionsProvider =
            Provider.of<VisionProvider>(context, listen: false);
        final profileProvider =
            Provider.of<ProfileProvider>(context, listen: false);
        _showStreamDetailsDialog(visionsProvider, profileProvider);
      });
    }
  }

  void _initializePhoneController() {
    _controller = ApiVideoLiveStreamController(
      initialAudioConfig: AudioConfig(bitrate: 128000),
      initialVideoConfig: VideoConfig(bitrate: 5000000),
      onConnectionSuccess: () => print('API Video Connection succeeded'),
      onConnectionFailed: (error) {
        print('API Video Connection failed: $error');
        _stopStreaming();
        _showErrorDialog('Connection failed', '$error');
      },
      onDisconnection: () {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Live Stream Disconnected')),
          );
        }
      },
      onError: (error) {
        _showErrorDialog('Live Stream Error', '$error');
      },
    );

    _controller.initialize().catchError((e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    });
  }

  void _initializeControllers() {
    if (_selectedCameraType == 'phone' && _controller == null) {
      _initializePhoneController();
    }
  }

  void _initializeExternalStream() async {
    _streamCheckTimer?.cancel();
    
    // Start polling for the HLS stream
    _streamCheckTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      final hlsUrl = '$FILE_HOST$rtmpStreamKey.m3u8';
      print('HLS URL: $hlsUrl');
      try {
        final response = await http.head(Uri.parse(hlsUrl));
        if (response.statusCode == 200) {
          timer.cancel();
          _initializeExternalPlayer(hlsUrl);
        }
      } catch (e) {
        print('Waiting for HLS stream to be available: $e');
      }
    });
  }

  void _initializeExternalPlayer(String hlsUrl) async {
    try {
      final mediaFormat = _getMediaFormat(
        _currentVision?.aspectRatio ?? '',
        _currentVision?.stereoMapping ?? ''
      );
      final bool isStandardVideo = mediaFormat == vr_player.MediaFormat.STANDARD;
      
      if (isStandardVideo) {
        if (_standardController != null) {
          await _standardController!.dispose();
        }
        final controller = standard_player.VideoPlayerController.network(hlsUrl);
        await controller.initialize();
        await controller.play();
        setState(() {
          _standardController = controller;
          _isExternalStreamActive = true;
        });
      } else {
        if (_vrController != null) {
          await _vrController!.dispose();
        }
        final controller = vr_player.VideoPlayerController.network(
          hlsUrl,
          videoPlayerOptions: vr_player.VideoPlayerOptions(
            mixWithOthers: true,
            mediaFormat: mediaFormat,
          ),
        );
        await controller.initialize();
        await controller.play();
        setState(() {
          _vrController = controller;
          _isExternalStreamActive = true;
        });
      }
    } catch (e) {
      print('Error initializing external player: $e');
      _showErrorDialog('External Camera Error', 'Failed to initialize external camera. Please check your stream settings and try again.');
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

  void startPoll(Poll poll) {
    setState(() {
      _currentPoll = poll;
      _isPollActive = true;
      _pollTimeRemainingSeconds = 60;
    });

    _pollSubscription = context
        .read<VisionProvider>()
        .getPollStream(poll.pk)
        .listen((updatedPoll) {
      setState(() {
        _currentPoll = updatedPoll;
      });
    });

    _pollTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_pollTimeRemainingSeconds > 0) {
          _pollTimeRemainingSeconds--;
        } else {
          stopPoll();
        }
      });
    });
  }

  void stopPoll() {
    _pollTimer?.cancel();
    _pollSubscription?.cancel();

    setState(() {
      _isPollActive = false;
      _pollTimeRemainingSeconds = 0;
      _showPollResults();
    });
  }

  void _showPollResults() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return PollResultsDialog(
          poll: _currentPoll!,
          timeRemaining: 'Closed',
          onClose: () {
            Navigator.of(context).pop();
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    if (_standardController != null) {
      _standardController!.dispose();
    }
    if (_vrController != null) {
      _vrController!.dispose();
    }
    _streamCheckTimer?.cancel();
    _nameController.dispose();
    _descriptionController.dispose();
    _viewerCountSubscription?.cancel();
    _liveChatService?.dispose();
    super.dispose();
  }

  // Create a Creator object (the recipient of the tip)
  final Creator creator = Creator(
    pk: 1001,
    subscriptionPrice: 9.99,
    subscribers: 5000,
    profilePicUrl: 'https://example.com/creators/cool_vr_creator.jpg',
    username: 'cool_vr_creator',
    bio: 'Creating mind-blowing VR experiences',
    isVerified: true,
  );

  void _toggleChatOverlay() {
    setState(() {
      _isChatOverlayVisible = !_isChatOverlayVisible;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: false,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(0),
        child: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle.light,
        ),
      ),
      body: Stack(
        children: [
          _selectedCameraType == 'external'
              ? _buildExternalVideoPlayer()
              : (_controller != null && _isCameraVisible)
                  ? ApiVideoCameraPreview(
                      controller: _controller,
                      fit: BoxFit.cover,
                    )
                  : Container(color: Colors.black),
          Column(
            children: [
              _buildHeader(() {
                Navigator.pop(context);
              }),
              if (_isStreaming)
                _buildActionButtons(),
              const Spacer(),
              if (!_isStreaming)
                _buildBottomButtons(),
              const SizedBox(height: 20),
            ],
          ),
          if (_currentVision != null && _isStreaming && _isChatOverlayVisible)
            Positioned(
              bottom: MediaQuery.of(context).viewInsets.bottom + 8,
              left: 0,
              right: 0,
              child: ChatModal(
                vision: _currentVision!,
                isOverlay: true,
                showBanOption: true,
                onTipPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (context) => TipBottomSheet(
                      onSendTip: (message, amount) async {
                        try {
                          if (_currentVision?.creator == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Creator not found')),
                            );
                            return;
                          }

                          final paymentsProvider = Provider.of<PaymentsProvider>(context, listen: false);
                          var tip = await paymentsProvider.sendTip(
                            amount: amount.toInt(),
                            creatorId: _currentVision!.creator!.pk,
                            visionId: _currentVision!.pk,
                            commentText: message,
                          );
                          
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Tip sent successfully!')),
                          );
                        } catch (e) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Failed to send tip: ${e.toString()}')),
                          );
                        }
                      },
                    ),
                  );
                }
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader(VoidCallback onClose) {
    final profileProvider = Provider.of<ProfileProvider>(context);
    final creator = profileProvider.creator;
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 16,
        left: 16,
        right: 16,
        bottom: 16,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withOpacity(0.4),
            Colors.transparent,
          ],
          stops: const [0.0, 1.0],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: CreatorInfoItem(
              creator: creator!,
            ),
          ),
          Row(
            children: [
              if (_isStreaming) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.error,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    children: [
                      const Text(
                        'LIVE',
                        style: TextStyle(
                          color: Colors.white,
                          fontFamily: AppFonts.gilroySemiBold,
                          fontSize: 14,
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
                            fontFamily: AppFonts.gilroySemiBold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 16),
              ],
              GestureDetector(
                onTap: onClose,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                  child: SvgPicture.asset(
                    'assets/icons/close.svg',
                    color: Colors.white,
                    width: 20,
                    height: 20,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return SizedBox(
      width: MediaQuery.of(context).size.width,
      child: Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 16, left: 16, right: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left side buttons
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SquareIconTextButton(
                  icon: _isMuted
                      ? SvgPicture.asset('assets/icons/creator/mic_on.svg', width: 28, height: 28)
                      : SvgPicture.asset('assets/icons/creator/mic_off.svg', width: 28, height: 28),
                  text: 'Mute',
                  color: _isMuted ? Theme.of(context).colorScheme.error : null,
                  onPressed: () async {
                    await _controller.toggleMute();
                    setState(() => _isMuted = !_isMuted);
                  },
                  size: 60,
                ),
                // const SizedBox(height: 16),
                // SquareIconTextButton(
                //   icon: SvgPicture.asset('assets/icons/poll.svg'),
                //   text: 'Poll',
                //   onPressed: () {
                //     if (_isPollActive) {
                //       showDialog(
                //         context: context,
                //         builder: (BuildContext context) {
                //           return PollResultsDialog(
                //             poll: _currentPoll!,
                //             timeRemaining: 'Closed',
                //             onClose: () {
                //               Navigator.of(context).pop();
                //             },
                //           );
                //         },
                //       );
                //     } else {
                //       showDialog(
                //         context: context,
                //         builder: (BuildContext context) {
                //           return CreatePollDialog(
                //             onCreatePoll: (String question, List<String> options) async {
                //               if (_currentVision != null) {
                //                 VisionProvider visionProvider =
                //                     Provider.of<VisionProvider>(context, listen: false);

                //                 Poll? createdPoll = await visionProvider.createPoll(
                //                     _currentVision!.pk, question, options);

                //                 if (createdPoll != null) {
                //                   startPoll(createdPoll);
                //                 } else {
                //                   ScaffoldMessenger.of(context).showSnackBar(
                //                     const SnackBar(
                //                         content: Text('Failed to create poll. Please try again.')),
                //                   );
                //                 }
                //               }
                //             },
                //           );
                //         },
                //       );
                //     }
                //   },
                //   color: _isPollActive ? Colors.green : null,
                //   size: 60,
                // ),
              ],
            ),
            
            // Right side buttons
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // SquareIconTextButton(
                //   icon: _isInvitePending
                //       ? SvgPicture.asset('assets/icons/cancel.svg')
                //       : SvgPicture.asset('assets/icons/creator/add_user.svg'),
                //   text: 'Collab',
                //   color: _isInvitePending ? Colors.red : null,
                //   onPressed: () {
                //     if (_isInvitePending && _invitedCreator != null) {
                //       showDialog(
                //         context: context,
                //         builder: (BuildContext context) {
                //           return AlertDialog(
                //             title: const Text('Cancel Invite'),
                //             content: const Text('Do you want to cancel the invite?'),
                //             actions: <Widget>[
                //               TextButton(
                //                 child: const Text('No'),
                //                 onPressed: () {
                //                   Navigator.of(context).pop();
                //                 },
                //               ),
                //               TextButton(
                //                 child: const Text('Yes'),
                //                 onPressed: () async {
                //                   final profileProvider =
                //                       Provider.of<ProfileProvider>(context, listen: false);

                //                   final result = await profileProvider.cancelInvite(_invitedCreator!);

                //                   if (result) {
                //                     setState(() {
                //                       _isInvitePending = false;
                //                     });

                //                     ScaffoldMessenger.of(context).showSnackBar(
                //                       const SnackBar(content: Text('Invite cancelled successfully')),
                //                     );
                //                   } else {
                //                     ScaffoldMessenger.of(context).showSnackBar(
                //                       const SnackBar(
                //                           content: Text('Failed to cancel invite. Please try again.')),
                //                     );
                //                   }

                //                   Navigator.of(context).pop();
                //                 },
                //               ),
                //             ],
                //           );
                //         },
                //       );
                //     } else {
                //       showModalBottomSheet(
                //         context: context,
                //         isScrollControlled: true,
                //         backgroundColor: Colors.transparent,
                //         builder: (BuildContext context) {
                //           return SendInviteBottomSheet(
                //             onInvite: (Creator creator) async {
                //               final profileProvider =
                //                   Provider.of<ProfileProvider>(context, listen: false);
                //               final result =
                //                   await profileProvider.sendInvite(creator, _currentVision!.pk);

                //               if (result) {
                //                 setState(() {
                //                   _invitedCreator = creator;
                //                 });

                //                 ScaffoldMessenger.of(context).showSnackBar(
                //                   SnackBar(
                //                     content: Text('Invite pending for ${creator.username}',
                //                         style: const TextStyle(color: Colors.white)),
                //                     duration: const Duration(seconds: 2),
                //                     backgroundColor: Theme.of(context).colorScheme.surface,
                //                   ),
                //                 );

                //                 setState(() {
                //                   _isInvitePending = true;
                //                 });
                //               } else {
                //                 ScaffoldMessenger.of(context).showSnackBar(
                //                   const SnackBar(content: Text('Failed to send invite')),
                //                 );
                //               }

                //               Navigator.of(context).pop();
                //             },
                //           );
                //         },
                //       );
                //     }
                //   },
                //   size: 60,
                // ),
                // const SizedBox(height: 16),
                SquareIconTextButton(
                  icon: const Icon(Icons.chat_bubble_outline, color: Colors.white, size: 24),
                  text: 'Chat',
                  onPressed: () {
                    if (_currentVision != null) {
                      _toggleChatOverlay();
                    }
                  },
                  size: 60,
                  color: _isChatOverlayVisible ? Theme.of(context).colorScheme.primary.withOpacity(0.2) : null,
                ),
                const SizedBox(height: 16),
                SquareIconTextButton(
                  icon: const Icon(Icons.stop, color: Colors.white),
                  text: 'Stop',
                  color: Theme.of(context).colorScheme.error,
                  onPressed: () async {
                    _stopStreaming();
                    setIsStreaming(false);
                  },
                  size: 60,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomButtons() {
    return OrientationBuilder(
      builder: (context, orientation) {
        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: orientation == Orientation.portrait ? 16 : 20,
            vertical: orientation == Orientation.portrait ? 20 : 16,
          ),
          child: orientation == Orientation.portrait
              ? Row(
                  children: _buildButtonList(),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: _buildButtonList(),
                ),
        );
      },
    );
  }

  void _toggleStreaming() async {
    setState(() => _isLoading = true);

    if(widget.isEvent) {
      await _startEventStreaming();
    } else {
      if (_isStreaming) {
        await _stopStreaming();
      } else {
        await _startStreaming();
      }
    }

    setState(() => _isLoading = false);
  }

  Future<void> _startStreaming() async {
    try {
      print(rtmpLink);
      print(_selectedCameraType);
      if (_selectedCameraType == 'phone') {
        _controller.startStreaming(streamKey: rtmpStreamKey, url: rtmpLink);
      } else {
        // For external camera, start checking for HLS stream
        _initializeExternalStream();
      }
      
      // Get current user info from profile provider
      final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
      final currentCreator = profileProvider.creator;
      
      // Create a Vision object for the current stream
      final creator = Creator(
        pk: currentCreator?.pk ?? 0,
        username: currentCreator?.username ?? 'unknown',
        profilePicUrl: currentCreator?.profilePicUrl ?? '',
        bio: currentCreator?.bio ?? '',
        isVerified: currentCreator?.isVerified ?? false,
        subscribers: currentCreator?.subscribers ?? 0,
        subscriptionPrice: currentCreator?.subscriptionPrice ?? 0,
      );

      setState(() {
        _currentVision = Vision(
          pk: DateTime.now().millisecondsSinceEpoch,
          title: _streamName,
          description: _description,
          url: rtmpLink + rtmpStreamKey,
          thumbnail: _thumbnail?.path ?? '',
          creator: creator,
          live: true,
          isLiked: false,
          likes: 0,
          views: 0,
          status: 'live',
          isLocked: false,
          createdAt: DateTime.now(),
          interests: _interests,
          aspectRatio: _selectedCameraType == 'external' ? _selectedAspectRatio : '16:9',
          stereoMapping: _selectedCameraType == 'external' ? _selectedStereoMapping : 'normal',
        );
        _isStreaming = true;
      });

      // Initialize viewer count tracking
      _initializeViewerCount();
    } catch (e) {
      _showErrorDialog('Error', 'Failed to start live stream: $e');
    }
  }

  void _initializeViewerCount() {
    if (_currentVision == null) return;

    _liveChatService = LiveChatService();
    _liveChatService?.initializeChat(_currentVision!);
    
    _viewerCountSubscription?.cancel();
    _viewerCountSubscription = _liveChatService?.viewerCountStream.listen((count) {
      if (mounted) {
        setState(() => _viewerCount = count);
      }
    });
  }

  Future<void> _stopStreaming() async {
    try {
      if (_selectedCameraType == 'phone') {
        await _controller.stopStreaming();
      } else {
        _streamCheckTimer?.cancel();
        if (_standardController != null) {
          await _standardController!.dispose();
          _standardController = null;
        }
        if (_vrController != null) {
          await _vrController!.dispose();
          _vrController = null;
        }
        setState(() {
          _isExternalStreamActive = false;
        });
      }
      _viewerCountSubscription?.cancel();
      _liveChatService?.dispose();
      setState(() {
        _isStreaming = false;
        _viewerCount = 0;
      });
    } catch (e) {
      _showErrorDialog('Error', 'Failed to stop live stream: $e');
    }
  }

  List<Widget> _buildButtonList() {
    return [
      if (_selectedCameraType == 'external')
        Expanded(
          child: SquareIconTextButton(
            icon: const Icon(Icons.camera_alt_outlined, color: Colors.white),
            text: 'Connect Camera',
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                ),
                backgroundColor: Theme.of(context).colorScheme.surface,
                builder: (BuildContext context) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Connect Camera',
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'RTMP URL',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontFamily: AppFonts.gilroyMedium,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          readOnly: true,
                          controller: TextEditingController(text: rtmpLink),
                          decoration: InputDecoration(
                            border: const OutlineInputBorder(),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 16),
                            fillColor: const Color(0xFF343434),
                            filled: true,
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.copy),
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: rtmpLink));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Text('RTMP URL Copied',
                                        style: TextStyle(color: Colors.white)),
                                    backgroundColor:
                                        Theme.of(context).colorScheme.primary,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Stream Key',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontFamily: AppFonts.gilroyMedium,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          readOnly: true,
                          controller: TextEditingController(text: rtmpStreamKey),
                          decoration: InputDecoration(
                            border: const OutlineInputBorder(),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 16),
                            fillColor: const Color(0xFF343434),
                            filled: true,
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.copy),
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: rtmpStreamKey));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Text('Stream Key Copied',
                                        style: TextStyle(color: Colors.white)),
                                    backgroundColor:
                                        Theme.of(context).colorScheme.primary,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Quality: $_selectedQuality',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontFamily: AppFonts.gilroyMedium,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Aspect Ratio: $_selectedAspectRatio',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontFamily: AppFonts.gilroyMedium,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Stereo Mapping: $_selectedStereoMapping',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontFamily: AppFonts.gilroyMedium,
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      if (_selectedCameraType == 'external') const SizedBox(width: 12, height: 12),
      Expanded(
        child: SquareIconTextButton(
          icon: const Icon(Icons.live_tv, color: Colors.white),
          text: 'Go Live!',
          onPressed: _isLoading ? () {} : _toggleStreaming,
          color: _isStreaming
              ? Theme.of(context).colorScheme.error
              : Theme.of(context).colorScheme.primary,
        ),
      ),
    ];
  }

  void _showStreamDetailsDialog(VisionProvider visionsProvider, ProfileProvider profileProvider) {
    String tempCameraType = 'phone';
    String tempAccessType = 'free';
    final TextEditingController priceController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            bool isPayPerView = tempAccessType == 'pay-per-view';
            String baseAccessType = isPayPerView ? 'premium' : tempAccessType;

            return Dialog(
              insetPadding: const EdgeInsets.all(24),
              child: SizedBox(
                width: MediaQuery.of(context).size.width,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),            
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'What should we call your Vision?',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontFamily: AppFonts.gilroyMedium,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => {
                              Navigator.of(context).pop(),
                              Navigator.of(context).pop(),
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: const Color(0xFF1E1E1E),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        ),
                        style: const TextStyle(color: Colors.white),
                        onChanged: (value) => _streamName = value,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Describe your Vision',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontFamily: AppFonts.gilroyMedium,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _descriptionController,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: const Color(0xFF1E1E1E),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          hintText: 'Description (max 250 characters)',
                          hintStyle: TextStyle(color: Colors.white.withOpacity(0.5), fontFamily: AppFonts.gilroyMedium),
                          counterText: '',
                        ),
                        style: const TextStyle(color: Colors.white, fontFamily: AppFonts.gilroyMedium),
                        minLines: 2,
                        maxLines: 6,
                        maxLength: 250,
                        onChanged: (value) => _description = value,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Select Camera Type',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontFamily: AppFonts.gilroyMedium,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: ['phone', 'external']
                            .map((type) => Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    child: ElevatedButton(
                                      onPressed: () {
                                        setState(() => tempCameraType = type);
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: tempCameraType == type
                                            ? Theme.of(context).colorScheme.primary
                                            : Theme.of(context).colorScheme.surface,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                          side: BorderSide(
                                            color: tempCameraType == type
                                                ? Colors.transparent
                                                : Colors.white,
                                            width: 1,
                                          ),
                                        ),
                                        minimumSize: const Size(0, 64),
                                      ),
                                      child: Text(type[0].toUpperCase() + type.substring(1)),
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                      if (tempCameraType == 'External') ...[
                        const SizedBox(height: 16),
                        Text(
                          'Aspect Ratio',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontFamily: AppFonts.gilroyMedium,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: ['16:9', 'VR180', 'VR360']
                              .map((ratio) => Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 4),
                                      child: ElevatedButton(
                                        onPressed: () {
                                          setState(() => _selectedAspectRatio = ratio);
                                          this.setState(() => _selectedAspectRatio = ratio);
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: _selectedAspectRatio == ratio
                                              ? Theme.of(context).colorScheme.primary
                                              : Theme.of(context).colorScheme.surface,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(8),
                                            side: BorderSide(
                                              color: _selectedAspectRatio == ratio
                                                  ? Colors.transparent
                                                  : Colors.white,
                                              width: 1,
                                            ),
                                          ),
                                          minimumSize: const Size(0, 64),
                                        ),
                                        child: Text(ratio == '16:9' ? 'Flat' : ratio),
                                      ),
                                    ),
                                  ))
                              .toList(),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Quality',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontFamily: AppFonts.gilroyMedium,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: ['1080p', '4K', '8K']
                              .map((quality) => Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 4),
                                      child: ElevatedButton(
                                        onPressed: () {
                                          setState(() => _selectedQuality = quality);
                                          this.setState(() => _selectedQuality = quality);
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: _selectedQuality == quality
                                              ? Theme.of(context).colorScheme.primary
                                              : Theme.of(context).colorScheme.surface,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(8),
                                            side: BorderSide(
                                              color: _selectedQuality == quality
                                                  ? Colors.transparent
                                                  : Colors.white,
                                              width: 1,
                                            ),
                                          ),
                                          minimumSize: const Size(0, 64),
                                        ),
                                        child: Text(quality),
                                      ),
                                    ),
                                  ))
                              .toList(),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Stereo Mapping',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontFamily: AppFonts.gilroyMedium,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: ['Normal', 'Side By Side', 'Top Bottom']
                              .map((mapping) => Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 4),
                                      child: ElevatedButton(
                                        onPressed: () {
                                          setState(() => _selectedStereoMapping = mapping);
                                          this.setState(() => _selectedStereoMapping = mapping);
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: _selectedStereoMapping == mapping
                                              ? Theme.of(context).colorScheme.primary
                                              : Theme.of(context).colorScheme.surface,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(8),
                                            side: BorderSide(
                                              color: _selectedStereoMapping == mapping
                                                  ? Colors.transparent
                                                  : Colors.white,
                                              width: 1,
                                            ),
                                          ),
                                          minimumSize: const Size(0, 64),
                                        ),
                                        child: Center(
                                          child: Text(
                                            mapping,
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ))
                              .toList(),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Text(
                        'Access Type',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontFamily: AppFonts.gilroyMedium,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: ['free', 'premium']
                            .map((type) => Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    child: ElevatedButton(
                                      onPressed: () {
                                        setState(() {
                                          tempAccessType = type;
                                          if (type == 'free') {
                                            priceController.clear();
                                          }
                                        });
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: baseAccessType == type
                                            ? Theme.of(context).colorScheme.primary
                                            : Theme.of(context).colorScheme.surface,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                          side: BorderSide(
                                            color: baseAccessType == type
                                                ? Colors.transparent
                                                : Colors.white,
                                            width: 1,
                                          ),
                                        ),
                                        minimumSize: const Size(0, 64),
                                      ),
                                      child: Text(
                                        type.toUpperCase(),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontFamily: AppFonts.gilroyBold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                      if (baseAccessType == 'premium') ...[
                        const SizedBox(height: 16),
                        CheckboxListTile(
                          value: isPayPerView,
                          onChanged: (bool? value) {
                            setState(() {
                              tempAccessType = value == true ? 'pay-per-view' : 'premium';
                              if (!value!) {
                                priceController.clear();
                              }
                            });
                          },
                          title: Text(
                            'Enable Pay-per-view',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontFamily: AppFonts.gilroyMedium,
                              fontSize: 14,
                            ),
                          ),
                          activeColor: Theme.of(context).colorScheme.primary,
                          checkColor: Colors.white,
                        ),
                        if (isPayPerView) ...[
                          const SizedBox(height: 16),
                          Text(
                            'Price (Credits)',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontFamily: AppFonts.gilroyMedium,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF343434),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: TextField(
                              controller: priceController,
                              keyboardType: TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 20,
                                ),
                                border: InputBorder.none,
                                hintText: 'Enter price in credits',
                                prefixIcon: Padding(
                                  padding: const EdgeInsets.all(12.0),
                                  child: SvgPicture.asset(
                                    'assets/icons/pov_coin.svg',
                                    width: 24,
                                    height: 24,
                                  ),
                                ),
                                hintStyle: TextStyle(
                                  fontFamily: AppFonts.gilroyMedium,
                                  fontSize: 16,
                                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.45),
                                ),
                              ),
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ],
                      const SizedBox(height: 16),
                      Text(
                        'Select Interests',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontFamily: AppFonts.gilroyMedium,
                        ),
                      ),
                      const SizedBox(height: 8),
                      HashtagSection(
                        onDelete: (index) {
                          setState(() {
                            _interests.removeAt(index);
                          });
                        },
                        onChange: (newValue) {
                          setState(() {
                            _interests.add(newValue);
                          });
                        },
                        profileProvider: profileProvider,
                        initialHashtags: _interests,
                      ),
                      const SizedBox(height: 16),
                      UploadImageItem(
                        label: 'Thumbnail',
                        onImageSelected: (File? image, String? _) {
                          setState(() => _thumbnail = image);
                        },
                      ),
                      const SizedBox(height: 24),
                      Center(
                        child: _isStreamLoading
                          ? CircularProgressIndicator(
                              color: Theme.of(context).colorScheme.primary,
                            )
                          : TextButton(
                              child: const Text('Start Stream'),
                              onPressed: () async {
                                // Close the keyboard
                                FocusScope.of(context).unfocus();

                                setState(() => _isStreamLoading = true);

                                try {
                                  if (_streamName.isEmpty) {
                                    _showErrorDialog("Missing Stream Name",
                                        'Please enter a stream name');
                                    return;
                                  }

                                  if (_description.isEmpty) {
                                    _showErrorDialog("Missing Description",
                                        'Please enter a description');
                                    return;
                                  }

                                  if (_interests.isEmpty) {
                                    _showErrorDialog("Missing Interests",
                                        'Please select at least one interest');
                                    return;
                                  }

                                  if (_thumbnail == null) {
                                    _showErrorDialog('Missing Thumbnail',
                                        'Please select a thumbnail image');
                                    return;
                                  }

                                  final response = await visionsProvider.createLiveVision(
                                    _streamName,
                                    _description,
                                    _interests,
                                    _thumbnail!.path,
                                    accessType: tempAccessType,
                                    priceCredits: tempAccessType == 'pay-per-view' && priceController.text.isNotEmpty 
                                        ? double.tryParse(priceController.text) 
                                        : null,
                                  );

                                  print(response);
                                  print(response['rtmp_stream_key']);

                                  final ipResponse = await http.get(Uri.parse('$streamingEnvBaseUrl/api/ip'));
                                  final ipData = jsonDecode(ipResponse.body);
                                  final publicIp = ipData['ip'];

                                  print(ipResponse);
                                  print(publicIp);
                                  
                                  setState(() {
                                    String streamApp = 'stream'; // Default 1080p
                                    if (_selectedQuality == '4K') {
                                      streamApp = 'stream4k';
                                    } else if (_selectedQuality == '8K') {
                                      streamApp = 'stream8k';
                                    }
                                    
                                    rtmpLink = 'rtmp://$publicIp:1935/$streamApp/';
                                    rtmpStreamKey = response['rtmp_stream_key'].toString();
                                  });

                                  // Only now set the final camera type and initialize appropriate controller
                                  this.setState(() {
                                    _selectedCameraType = tempCameraType;
                                    _selectedAccessType = tempAccessType;
                                  });

                                  if (tempCameraType == 'phone') {
                                    _initializeControllers();
                                  } else {
                                    _initializeExternalStream();
                                  }

                                  Navigator.of(context).pop();
                                } catch (error) {
                                  _showErrorDialog('Error', 'An error occurred while starting the stream: $error');
                                } finally {
                                  setState(() => _isStreamLoading = false);
                                }
                              },
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void setIsStreaming(bool isStreaming) {
    setState(() => _isStreaming = isStreaming);
  }

  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            child: const Text('OK'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  void _activateEventLivestreamAndInit() async {
    print("Activating event livestream for eventId: ${widget.eventId}");

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final eventProvider = Provider.of<EventProvider>(context, listen: false);
      // Add a timeout to help catch hanging API responses:
      final result = await eventProvider
          .activateEventLivestream(widget.eventId!)
          .timeout(const Duration(seconds: 15));
      print("Activation result: $result");
      
      if (result['error'] != null && result['error'] == true) {
        // Dismiss loading dialog first
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        }
        // Then show error dialog with retry option
        _showErrorDialogWithRetry(
          'Activation Error', 
          result['message'] ?? 'Failed to activate event livestream',
          () => _activateEventLivestreamAndInit()
        );
        return;
      }

      final ipResponse = await http
          .get(Uri.parse('$streamingEnvBaseUrl/api/ip'))
          .timeout(const Duration(seconds: 10));
      final ipData = jsonDecode(ipResponse.body);
      final publicIp = ipData['ip'];
      String streamApp = 'stream';
      if (_selectedQuality == '4K') {
        streamApp = 'stream4k';
      } else if (_selectedQuality == '8K') {
        streamApp = 'stream8k';
      }
      setState(() {
        rtmpLink = 'rtmp://$publicIp:1935/$streamApp/';
        rtmpStreamKey = result['rtmp_stream_key'].toString();
      });
      print("RTMP settings: Link:$rtmpLink, Key:$rtmpStreamKey");
      
      // Dismiss loading dialog on success
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    } catch (e) {
      print("Exception in activation: $e");
      // Dismiss loading dialog first
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      // Then show error dialog with retry option
      _showErrorDialogWithRetry(
        'Error', 
        'Failed to activate event livestream: $e',
        () => _activateEventLivestreamAndInit()
      );
    }
  }

  // New method for showing error dialog with retry functionality
  void _showErrorDialogWithRetry(String title, String message, VoidCallback onRetry) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            child: const Text('Close'),
            onPressed: () => Navigator.of(context).pop(),
          ),
          TextButton(
            child: const Text('Retry'),
            onPressed: () {
              Navigator.of(context).pop();
              onRetry();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _startEventStreaming() async {
    try {
      print('selectedCameraType: $_selectedCameraType');
      if (_selectedCameraType == 'phone') {
        await _controller.startStreaming(streamKey: rtmpStreamKey, url: rtmpLink);
      } else {
        _initializeExternalStream();
      }
      setState(() {
        _isStreaming = true;
      });
      _initializeViewerCount();
    } catch (e) {
      _showErrorDialog('Error', 'Failed to start event streaming: $e');
    }
  }

  Widget _buildExternalVideoPlayer() {
    if (!_isExternalStreamActive) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: Text(
            'Waiting for external camera connection...',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }
    
    final mediaFormat = _getMediaFormat(
      _currentVision?.aspectRatio ?? '',
      _currentVision?.stereoMapping ?? ''
    );
    final bool isStandardVideo = mediaFormat == vr_player.MediaFormat.STANDARD;
    
    if (isStandardVideo && _standardController != null) {
      return StandardVideoPlayer(
        key: _standardPlayerKey,
        controller: _standardController!,
        onError: (error) {
          _showErrorDialog('External Camera Error', error.toString());
        },
      );
    } else if (!isStandardVideo && _vrController != null) {
      return VRVideoPlayer(
        key: _vrPlayerKey,
        controller: _vrController!,
        mediaFormat: mediaFormat,
        onError: (error) {
          _showErrorDialog('External Camera Error', error.toString());
        },
        fullscreen: false,
      );
    }
    
    return Container(color: Colors.black);
  }
}