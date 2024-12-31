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
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/widgets/buttons/SquaredIconTextButton.dart';
import 'package:pov/widgets/creator/creator_info_item.dart';
import 'package:pov/widgets/form/UploadImageItem.dart';
import 'package:haishin_kit/rtmp_connection.dart';
import 'package:haishin_kit/rtmp_stream.dart';
import 'package:haishin_kit/stream_view_texture.dart';

class CreatorPOVScreen extends StatefulWidget {
  const CreatorPOVScreen({super.key});

  @override
  _CreatorPOVScreenState createState() => _CreatorPOVScreenState();
}

class _CreatorPOVScreenState extends State<CreatorPOVScreen> {
  late ApiVideoLiveStreamController _controller;
  RtmpConnection? _connection;
  RtmpStream? _stream;
  bool _isStreaming = false;
  bool _isLoading = false;
  bool _isStreamLoading = false;
  bool _isExternalStreamActive = false;
  bool _isMuted = false;
  bool _isInvitePending = false;
  bool _isPollActive = false;
  bool _isCameraVisible = false;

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

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initializeControllers();

    // Show the dialog when the screen is initialized
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final visionsProvider =
          Provider.of<VisionProvider>(context, listen: false);
      final profileProvider =
          Provider.of<ProfileProvider>(context, listen: false);

      _showStreamDetailsDialog(visionsProvider, profileProvider);
    });
  }

  void _initializeControllers() {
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Live Stream Disconnected')),
        );
      },
      onError: (error) {
        _showErrorDialog('Live Stream Error', '$error');
      },
    );

    _controller.initialize().catchError((e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    });

    // _initializeHaishinKit();
  }

  void _initializeHaishinKit() async {
    try {
      RtmpConnection connection = await RtmpConnection.create();
      connection.eventChannel.receiveBroadcastStream().listen(
        (event) async  {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            print("Haishin Kit event: $event");
            
            if (event["data"] != null &&
                event["data"]["code"] == 'NetConnection.Connect.Success') {
              _stream?.play(rtmpStreamKey);
              setState(() {
                _isExternalStreamActive = true;
              });
            }
          });
        },
        onError: (error) {
          print("Haishin Kit error: $error");
          // Handle error appropriately
        },
      );

      RtmpStream stream = await RtmpStream.create(connection);

      setState(() {
        _connection = connection;
        _stream = stream;
      });
    } catch (e) {
      print("Error initializing Haishin Kit: $e");
      // Handle error appropriately, maybe show a dialog to the user
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _stream?.dispose();
    _connection?.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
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
          _isExternalStreamActive
              ? StreamViewTexture(_stream)
              : ApiVideoCameraPreview(
                  controller: _controller,
                  fit: BoxFit.cover,
                ),
          Column(
            children: [
              _buildHeader(creator, () {
                Navigator.pop(context);
              }),
              const Spacer(),
              if (_isStreaming)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildSideButtons(),
                ),
              const SizedBox(height: 20),
              if (!_isStreaming) ...[
                _buildBottomButtons(),
              ],
              const SizedBox(height: 72),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(Creator creator, VoidCallback onClose) {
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
              creator: creator,
            ),
          ),
          Row(
            children: [
              if (_isStreaming)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.error,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'LIVE',
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: AppFonts.gilroySemiBold,
                      fontSize: 14,
                    ),
                  ),
                ),
              const SizedBox(width: 16),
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

  Widget _buildSideButtons() {
    return Align(
      alignment: Alignment.bottomRight,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // SquareIconTextButton(
          //   icon: SvgPicture.asset(_isCameraVisible
          //       ? 'assets/icons/creator/hide_camera.svg'
          //       : 'assets/icons/creator/show_camera.svg'),
          //   text: _isCameraVisible ? 'Hide' : 'Show',
          //   onPressed: () {
          //     //TODO : Implement toggle camera visibility

          //     setState(() {
          //       _isCameraVisible = !_isCameraVisible;
          //     });
          //   },
          // ),
          const SizedBox(height: 16),
          SquareIconTextButton(
            icon: _isMuted
                ? SvgPicture.asset('assets/icons/creator/mic_on.svg')
                : SvgPicture.asset('assets/icons/creator/mic_off.svg'),
            text: 'Mute',
            onPressed: () async {
              await _controller.toggleMute();
              setState(() => _isMuted = !_isMuted);
            },
          ),
          const SizedBox(height: 16),
          SquareIconTextButton(
            icon: SvgPicture.asset('assets/icons/poll.svg'),
            text: 'Poll',
            onPressed: () {
              if (_isPollActive) {
                showDialog(
                  context: context,
                  builder: (BuildContext context) {
                    return PollResultsDialog(
                      poll: _currentPoll!,
                      timeRemaining: '${_pollTimeRemainingSeconds}s',
                      onClose: () {
                        Navigator.of(context).pop();
                      },
                    );
                  },
                );
              } else {
                showDialog(
                  context: context,
                  builder: (BuildContext context) {
                    return CreatePollDialog(
                      onCreatePoll:
                          (String question, List<String> options) async {
                        if (_currentVision != null) {
                          VisionProvider visionProvider =
                              Provider.of<VisionProvider>(context,
                                  listen: false);

                          Poll? createdPoll = await visionProvider.createPoll(
                              _currentVision!.pk, question, options);

                          if (createdPoll != null) {
                            startPoll(createdPoll);
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text(
                                      'Failed to create poll. Please try again.')),
                            );
                          }
                        }
                      },
                    );
                  },
                );
              }
            },
            color: _isPollActive ? Colors.green : null,
          ),
          const SizedBox(height: 16),
          SquareIconTextButton(
            icon: _isInvitePending
                ? SvgPicture.asset('assets/icons/cancel.svg')
                : SvgPicture.asset('assets/icons/creator/add_user.svg'),
            text: 'Collab',
            color: _isInvitePending ? Colors.red : null,
            onPressed: () {
              if (_isInvitePending && _invitedCreator != null) {
                showDialog(
                  context: context,
                  builder: (BuildContext context) {
                    return AlertDialog(
                      title: const Text('Cancel Invite'),
                      content: const Text('Do you want to cancel the invite?'),
                      actions: <Widget>[
                        TextButton(
                          child: const Text('No'),
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                        ),
                        TextButton(
                          child: const Text('Yes'),
                          onPressed: () async {
                            final profileProvider =
                                Provider.of<ProfileProvider>(context,
                                    listen: false);

                            final result = await profileProvider.cancelInvite(_invitedCreator!);

                            if (result) {
                              setState(() {
                                _isInvitePending = false;
                              });

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content:
                                        Text('Invite cancelled successfully')),
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Failed to cancel invite. Please try again.')),
                              );
                            }

                            Navigator.of(context).pop();
                          },
                        ),
                      ],
                    );
                  },
                );
              } else {
                // Original collab button functionality
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (BuildContext context) {
                    return SendInviteBottomSheet(
                      onInvite: (Creator creator) async {
                        final profileProvider = Provider.of<ProfileProvider>(
                            context,
                            listen: false);
                        final result = await profileProvider.sendInvite(
                            creator, _currentVision!.pk);

                        if (result) {
                          setState(() {
                            _invitedCreator = creator;
                          });
                          
                          // Show snackbar for pending invite
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  'Invite pending for ${creator.username}', style: const TextStyle(color: Colors.white)),
                              duration: const Duration(seconds: 2),
                              backgroundColor: Theme.of(context).colorScheme.surface,

                            ),
                          );

                          // Change Collab button to red with cancel icon
                          setState(() {
                            _isInvitePending = true;
                          });
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Failed to send invite'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        }

                        Navigator.of(context).pop();
                      },
                    );
                  },
                );
              }
            },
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
          ),
        ],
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

    if (_isStreaming) {
      await _stopStreaming();
    } else {
      await _startStreaming();
    }

    setState(() => _isLoading = false);
  }

  Future<void> _startStreaming() async {
    try {
      print(rtmpLink);
     _controller.startStreaming(streamKey: rtmpStreamKey, url: rtmpLink);
      //TODO: _connection?.connect(rtmpLink);
      setState(() {
        _isStreaming = true;
      });
    } catch (e) {
      _showErrorDialog('Error', 'Failed to start live stream: $e');
    }
  }

  Future<void> _stopStreaming() async {
    try {
      await _controller.stopStreaming();
      _connection?.close();
      setState(() {
        _isStreaming = false;
        _isExternalStreamActive = false;
      });
    } catch (e) {
      _showErrorDialog('Error', 'Failed to stop live stream: $e');
    }
  }

  List<Widget> _buildButtonList() {
    return [
      Expanded(
        child: ElevatedButton(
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
                        'You can connect your camera to this RTMP stream:',
                        style: Theme.of(context).textTheme.bodyLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      Column(
                        children: [
                          TextField(
                            readOnly: true,
                            controller: TextEditingController(
                                text: (rtmpLink + rtmpStreamKey)),
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 16),
                              fillColor: Color(0xFF343434),
                              filled: true,
                            ),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            height: 56,
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Theme.of(context).colorScheme.primary,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () {
                                Clipboard.setData(ClipboardData(
                                    text: rtmpLink + rtmpStreamKey));
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Text('Copied to Clipboard', style: TextStyle(color: Colors.white)),
                                    backgroundColor: Theme.of(context).colorScheme.primary,
                                  ),
                                );
                              },
                              child: const Text('Copy'),
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ],
                  ),
                );
              },
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4A4A4A),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            minimumSize: const Size.fromHeight(64),
          ),
          child: const Text(
            'Connect Camera',
            style: TextStyle(
              fontSize: 16,
              fontFamily: AppFonts.gilroySemiBold,
            ),
          ),
        ),
      ),
      const SizedBox(width: 12, height: 12),
      Expanded(
        child: ElevatedButton(
          onPressed: _isLoading ? null : _toggleStreaming,
          style: ElevatedButton.styleFrom(
            backgroundColor: _isStreaming
                ? Theme.of(context).colorScheme.error
                : Theme.of(context).colorScheme.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            minimumSize: const Size.fromHeight(64),
          ),
          child: _isLoading
              ? const CircularProgressIndicator(color: Colors.white)
              : const Text(
                  'Go Live!',
                  style: TextStyle(
                    fontSize: 16,
                    fontFamily: AppFonts.gilroySemiBold,
                  ),
                ),
        ),
      ),
    ];
  }

  void _showStreamDetailsDialog(VisionProvider visionsProvider, ProfileProvider profileProvider) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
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
                              );

                              print(response);
                              print(response['rtmp_stream_key']);

                              final ipResponse = await http.get(Uri.parse('$streamingEnvBaseUrl/api/ip'));
                              final ipData = jsonDecode(ipResponse.body);
                              final publicIp = ipData['ip'];

                              print(ipResponse);
                              print(publicIp);
                              
                              setState(() {
                                rtmpLink = 'rtmp://$publicIp:1935/stream4k/';
                                rtmpStreamKey = response['rtmp_stream_key'].toString();
                              });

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
}