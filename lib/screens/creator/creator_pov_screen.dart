import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:pov/models/hashtag.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:textfield_tags/textfield_tags.dart';
import 'package:apivideo_live_stream/apivideo_live_stream.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/widgets/buttons/SquaredIconTextButton.dart';
import 'package:pov/widgets/creator/creator_info_item.dart';
import 'package:pov/widgets/form/UploadImageItem.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:textfield_tags/textfield_tags.dart';

class CreatorPOVScreen extends StatefulWidget {
  @override
  _CreatorPOVScreenState createState() => _CreatorPOVScreenState();
}

class _CreatorPOVScreenState extends State<CreatorPOVScreen> {
  late ApiVideoLiveStreamController _controller;
  bool _isStreaming = false;
  bool _isLoading = false;
  String _streamName = '';
  String rtmpLink = 'rtmp://10.10.153.2:1935/stream4k/';
  String rtmpStreamKey = 'rtytijukfgjdfhyjktktu';
  String _description = '';
  List<String> _interests = [];
  File? _thumbnail;
  final TextfieldTagsController _interestsController =
      TextfieldTagsController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = ApiVideoLiveStreamController(
      initialAudioConfig: AudioConfig(bitrate: 128000),
      initialVideoConfig: VideoConfig(bitrate: 35000000),
      onConnectionSuccess: () => print('Connection succeeded'),
      onConnectionFailed: (error) {
        print('Connection failed: $error');
        _showErrorDialog('Connection failed', '$error');
        setIsStreaming(false);
      },
      onDisconnection: () {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Disconnected')));
        setIsStreaming(false);
      },
      onError: (error) {
        _showErrorDialog('Error', '$error');
        setIsStreaming(false);
      },
    );
    _controller.initialize().catchError((e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    });

    // Show the dialog when the screen is initialized
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final visionsProvider =
          Provider.of<VisionProvider>(context, listen: false);
      // _showStreamDetailsDialog(visionsProvider);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    _interestsController.dispose();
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
          ApiVideoCameraPreview(
            controller: _controller,
            fit: BoxFit.cover,
          ),
          Column(
            children: [
              _buildHeader(creator, () {
                Navigator.pop(context);
              }),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildSideButtons(),
              ),
              const SizedBox(height: 20),
              _buildBottomButtons(),
              const SizedBox(height: 64),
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
          SquareIconTextButton(
            icon: Icons.camera_alt,
            text: 'Camera',
            onPressed: () {
              // Handle camera toggle
            },
          ),
          const SizedBox(height: 16),
          SquareIconTextButton(
            icon: Icons.mic,
            text: 'Mute',
            onPressed: () {
              // Handle mute
            },
          ),
          const SizedBox(height: 16),
          SquareIconTextButton(
            icon: Icons.swap_horiz,
            text: 'Flip',
            onPressed: () {
              // Handle camera flip
            },
          ),
          const SizedBox(height: 16),
          SquareIconTextButton(
            icon: Icons.photo_library,
            text: 'Gallery',
            onPressed: () {
              // Handle gallery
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

  List<Widget> _buildButtonList() {
    return [
      Expanded(
        child: ElevatedButton(
          onPressed: () {
            // Implement camera connection logic here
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
          onPressed: _isLoading ? null : _goLive,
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
              : Text(
                  _isStreaming ? 'Stop Streaming' : 'Go Live!',
                  style: const TextStyle(
                    fontSize: 16,
                    fontFamily: AppFonts.gilroySemiBold,
                  ),
                ),
        ),
      ),
    ];
  }

  void _showStreamDetailsDialog(VisionProvider visionsProvider) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          insetPadding: EdgeInsets.all(24),
          child: Container(
            width: MediaQuery.of(context).size.width,
            child: SingleChildScrollView(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.max,
                children: [
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Stream Name'),
                    onChanged: (value) => _streamName = value,
                  ),
                  TextField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(labelText: 'Description'),
                    maxLines: 3,
                    onChanged: (value) => _description = value,
                  ),
                  const SizedBox(height: 16),
                  InterestsAutoCompleteTags(),
                  const SizedBox(height: 16),
                  UploadImageItem(
                    label: 'Thumbnail',
                    onImageSelected: (File? image) {
                      setState(() => _thumbnail = image);
                    },
                  ),
                  const SizedBox(height: 24),
                  TextButton(
                    child: const Text('Start Stream'),
                    onPressed: () async {
                      _interests =
                          _interestsController.getTags?.cast<String>() ?? [];

                      final response = await visionsProvider.createLiveVision(
                        _streamName,
                        _description,
                        _interests,
                        _thumbnail!.path,
                      );

                      print(response);

                      setState(() {
                        rtmpLink = response['rtmp_stream_link'];
                        rtmpStreamKey = response['rtmp_stream_key'];
                      });

                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _goLive() async {
    if (_isStreaming) {
      await _controller.stopStreaming();
      setIsStreaming(false);
    } else {
      // if (_streamName.isEmpty ||
      //     _description.isEmpty ||
      //     _interests.isEmpty ||
      //     _thumbnail == null) {
      //   ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      //       content: Text('Please fill all fields and select a thumbnail')));
      //   return;
      // }

      setState(() => _isLoading = true);

      try {
        await _controller.startStreaming(
            streamKey: rtmpStreamKey, url: rtmpLink);
        setIsStreaming(true);

        // final visionProvider =
        //     Provider.of<VisionProvider>(context, listen: false);

        // final result = await visionProvider.createLiveVision(
        //   _streamName,
        //   _description,
        //   _interests,
        //   _thumbnail!.path,
        // );

        // if (result.containsKey('vision') &&
        //     result.containsKey('rtmp_stream_link')) {
        //   final rtmpStreamLink = result['rtmp_stream_link'];
        //   await _controller.startStreaming(streamKey: '', url: rtmpStreamLink);
        //   setIsStreaming(true);
        // } else {
        //   throw Exception('Invalid response from server');
        // }
      } catch (e) {
        _showErrorDialog('Error', 'Failed to start live stream: $e');
      } finally {
        setState(() => _isLoading = false);
      }
    }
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

class InterestsAutoCompleteTags extends StatefulWidget {
  const InterestsAutoCompleteTags({Key? key}) : super(key: key);

  @override
  State<InterestsAutoCompleteTags> createState() =>
      _InterestsAutoCompleteTagsState();
}

class _InterestsAutoCompleteTagsState extends State<InterestsAutoCompleteTags> {
  late double _distanceToField;
  late StringTagController _interestsController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _distanceToField = MediaQuery.of(context).size.width;
  }

  @override
  void initState() {
    super.initState();
    _interestsController = StringTagController();
  }

  @override
  void dispose() {
    super.dispose();
    _interestsController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = Provider.of<ProfileProvider>(context);

    return Autocomplete<String>(
      optionsViewBuilder: (context, onSelected, options) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
          child: Align(
            alignment: Alignment.topCenter,
            child: Material(
              elevation: 4.0,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: options.length,
                  itemBuilder: (BuildContext context, int index) {
                    final String option = options.elementAt(index);
                    return TextButton(
                      onPressed: () {
                        onSelected(option);
                      },
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '#$option',
                          textAlign: TextAlign.left,
                          style: const TextStyle(
                            color: Color(0xFF9CCC65),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
      optionsBuilder: (TextEditingValue textEditingValue) async {
        if (textEditingValue.text == '') {
          return const Iterable<String>.empty();
        }
        final List<HashTag> hashTags =
            await profileProvider.searchInterests(textEditingValue.text);
        return hashTags.map((hashTag) => hashTag.name);
      },
      onSelected: (String selectedTag) {
        _interestsController.onTagSubmitted(selectedTag);
      },
      fieldViewBuilder:
          (context, textEditingController, focusNode, onFieldSubmitted) {
        return TextFieldTags<String>(
          textEditingController: textEditingController,
          focusNode: focusNode,
          textfieldTagsController: _interestsController,
          initialTags: const [],
          textSeparators: const [' ', ','],
          letterCase: LetterCase.normal,
          validator: (String tag) {
            if (tag.length < 3) {
              return 'Interest must be at least 3 characters long';
            } else if (_interestsController.getTags!.contains(tag)) {
              return 'You\'ve already entered that';
            }
            return null;
          },
          inputFieldBuilder: (context, inputFieldValues) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10.0),
              child: TextField(
                controller: inputFieldValues.textEditingController,
                focusNode: inputFieldValues.focusNode,
                decoration: InputDecoration(
                  isDense: true,
                  border: const OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Color(0xFF9CCC65),
                      width: 1.0,
                    ),
                  ),
                  focusedBorder: const OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Color(0xFF9CCC65),
                      width: 1.0,
                    ),
                  ),
                  hintText: inputFieldValues.tags.isNotEmpty
                      ? ''
                      : "Enter interests...",
                  errorText: inputFieldValues.error,
                  prefixIconConstraints:
                      BoxConstraints(maxWidth: _distanceToField * 0.74),
                  prefixIcon: inputFieldValues.tags.isNotEmpty
                      ? SingleChildScrollView(
                          controller: inputFieldValues.tagScrollController,
                          scrollDirection: Axis.horizontal,
                          child: Row(
                              children: inputFieldValues.tags.map((String tag) {
                            return Container(
                              decoration: const BoxDecoration(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(20.0),
                                ),
                                color: Color(0xFF9CCC65),
                              ),
                              margin: const EdgeInsets.only(right: 10.0),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10.0, vertical: 5.0),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  InkWell(
                                    child: Text(
                                      '#$tag',
                                      style:
                                          const TextStyle(color: Colors.white),
                                    ),
                                    onTap: () {
                                      //print("$tag selected");
                                    },
                                  ),
                                  const SizedBox(width: 4.0),
                                  InkWell(
                                    child: const Icon(
                                      Icons.cancel,
                                      size: 14.0,
                                      color: Color.fromARGB(255, 233, 233, 233),
                                    ),
                                    onTap: () {
                                      inputFieldValues.onTagRemoved(tag);
                                    },
                                  )
                                ],
                              ),
                            );
                          }).toList()),
                        )
                      : null,
                ),
                onChanged: inputFieldValues.onTagChanged,
                onSubmitted: inputFieldValues.onTagSubmitted,
              ),
            );
          },
        );
      },
    );
  }
}

// import 'dart:io';

// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:flutter_svg/svg.dart';
// import 'package:photo_gallery/photo_gallery.dart';
// import 'package:pov/models/creator.dart';
// import 'package:pov/themes/app_fonts.dart';
// import 'package:pov/widgets/buttons/SquaredIconTextButton.dart';
// import 'package:pov/widgets/creator/creator_info_item.dart';
// import 'package:transparent_image/transparent_image.dart';
// import 'package:permission_handler/permission_handler.dart';
// import 'package:camerawesome/camerawesome_plugin.dart';
// import 'dart:ui';

// class CreatorPOVScreen extends StatefulWidget {
//   @override
//   _CreatorPOVScreenState createState() => _CreatorPOVScreenState();
// }

// class _CreatorPOVScreenState extends State<CreatorPOVScreen>
//     with SingleTickerProviderStateMixin {
//   late TabController _tabController;
//   List<Medium> _media = [];
//   List<Album> _albums = [];
//   bool _loading = false;
//   bool _showGallery = false;

//   @override
//   void initState() {
//     super.initState();
//     _tabController = TabController(length: 2, vsync: this);
//   }

//   Future<void> _requestGalleryPermission() async {
//     PermissionStatus status;

//     // For iOS 14+ and Android 13+, we need to request multiple permissions
//     if (Platform.isIOS ||
//         (Platform.isAndroid &&
//             int.parse(Platform.operatingSystemVersion.split('.')[0]) >= 13)) {
//       status = await _requestPhotosAndVideosPermissions();
//     } else {
//       status = await Permission.storage.request();
//     }

//     if (status.isGranted) {
//       setState(() {
//         _showGallery = true;
//       });
//       _fetchGalleryContent();
//     } else if (status.isPermanentlyDenied) {
//       // The user opted to never again see the permission request dialog for this
//       // app. The only way to change the permission's status now is to let the
//       // user manually enable it in the system settings.
//       _showSettingsDialog();
//     } else {
//       ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text('Permission to access gallery was denied')));
//     }
//   }

//   Future<PermissionStatus> _requestPhotosAndVideosPermissions() async {
//     Map<Permission, PermissionStatus> statuses = await [
//       Permission.photos,
//       Permission.videos,
//     ].request();

//     // If all permissions are granted, return granted status
//     if (statuses.values.every((status) => status.isGranted)) {
//       return PermissionStatus.granted;
//     }
//     // If any permission is permanently denied, return permanently denied status
//     else if (statuses.values.any((status) => status.isPermanentlyDenied)) {
//       return PermissionStatus.permanentlyDenied;
//     }
//     // Otherwise, return denied status
//     else {
//       return PermissionStatus.denied;
//     }
//   }

//   void _showSettingsDialog() {
//     showDialog(
//       context: context,
//       builder: (BuildContext context) => AlertDialog(
//         title: const Text('Permissions Required'),
//         content: const Text(
//             'Please enable gallery access in your settings to use this feature.'),
//         actions: <Widget>[
//           TextButton(
//             child: const Text('Cancel'),
//             onPressed: () => Navigator.of(context).pop(),
//           ),
//           TextButton(
//             child: const Text('Open Settings'),
//             onPressed: () {
//               Navigator.of(context).pop();
//               openAppSettings();
//             },
//           ),
//         ],
//       ),
//     );
//   }

//   Future<void> _fetchGalleryContent() async {
//     setState(() => _loading = true);

//     try {
//       List<Album> imageAlbums = await PhotoGallery.listAlbums();
//       MediaPage imagePage = await imageAlbums.first.listMedia();

//       setState(() {
//         _media = imagePage.items;
//         _albums = imageAlbums;
//         _loading = false;
//       });
//     } catch (e) {
//       print('Error fetching gallery content: $e');
//       setState(() => _loading = false);
//       ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text('Failed to load gallery content')));
//     }
//   }

//   // Create a Creator object (the recipient of the tip)
//   final Creator creator = Creator(
//     pk: 1001,
//     subscriptionPrice: 9.99,
//     subscribers: 5000,
//     profilePicUrl: 'https://example.com/creators/cool_vr_creator.jpg',
//     username: 'cool_vr_creator',
//     bio: 'Creating mind-blowing VR experiences',
//     isVerified: true,
//   );

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       extendBodyBehindAppBar: true,
//       appBar: PreferredSize(
//         preferredSize: const Size.fromHeight(0),
//         child: AppBar(
//           backgroundColor: Colors.transparent,
//           elevation: 0,
//           systemOverlayStyle: SystemUiOverlayStyle.light,
//         ),
//       ),
//       body: Stack(
//         children: [
//           CameraAwesomeBuilder.awesome(
//             saveConfig: SaveConfig.video(),
//             sensorConfig: SensorConfig.single(
//               sensor: Sensor.position(SensorPosition.back),
//               aspectRatio: CameraAspectRatios.ratio_16_9,
//             ),
//             enablePhysicalButton: false,
//             previewFit: CameraPreviewFit.cover,
//           ),
//           Column(
//             children: [
//               _buildHeader(creator, () {
//                 Navigator.pop(context);
//               }),
//               const Spacer(),
//               Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 16),
//                 child: _buildSideButtons(),
//               ),
//               const SizedBox(height: 20),
//               _buildBottomButtons(),
//               const SizedBox(height: 64),
//             ],
//           ),
//           if (_showGallery) _buildGalleryOverlay(),
//         ],
//       ),
//     );
//   }

//   Widget _buildHeader(Creator creator, VoidCallback onClose) {
//     return Container(
//       padding: EdgeInsets.only(
//         top: MediaQuery.of(context).padding.top + 16,
//         left: 16,
//         right: 16,
//         bottom: 16,
//       ),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           begin: Alignment.topCenter,
//           end: Alignment.bottomCenter,
//           colors: [
//             Colors.black.withOpacity(0.4),
//             Colors.transparent,
//           ],
//           stops: const [0.0, 1.0],
//         ),
//       ),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           Expanded(
//             child: CreatorInfoItem(
//               creator: creator,
//             ),
//           ),
//           Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                 decoration: BoxDecoration(
//                   color: Theme.of(context).colorScheme.error,
//                   borderRadius: BorderRadius.circular(4),
//                 ),
//                 child: const Text(
//                   'LIVE',
//                   style: TextStyle(
//                     color: Colors.white,
//                     fontFamily: AppFonts.gilroySemiBold,
//                     fontSize: 14,
//                   ),
//                 ),
//               ),
//               const SizedBox(width: 16),
//               GestureDetector(
//                 onTap: onClose,
//                 child: Container(
//                   padding: const EdgeInsets.all(8),
//                   decoration: BoxDecoration(
//                     color: Colors.black.withOpacity(0.5),
//                     shape: BoxShape.circle,
//                   ),
//                   child: SvgPicture.asset(
//                     'assets/icons/close.svg',
//                     color: Colors.white,
//                     width: 20,
//                     height: 20,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildSideButtons() {
//     return Align(
//       alignment: Alignment.bottomRight,
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           SquareIconTextButton(
//             icon: Icons.camera_alt,
//             text: 'Camera',
//             onPressed: () {
//               // Handle camera toggle
//             },
//           ),
//           const SizedBox(height: 16),
//           SquareIconTextButton(
//             icon: Icons.mic,
//             text: 'Mute',
//             onPressed: () {
//               // Handle mute
//             },
//           ),
//           const SizedBox(height: 16),
//           SquareIconTextButton(
//             icon: Icons.swap_horiz,
//             text: 'Flip',
//             onPressed: () {
//               // Handle camera flip
//             },
//           ),
//           const SizedBox(height: 16),
//           SquareIconTextButton(
//             icon: Icons.photo_library,
//             text: 'Gallery',
//             onPressed: _requestGalleryPermission,
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildBottomButtons() {
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
//       child: Row(
//         children: [
//           Expanded(
//             child: ElevatedButton(
//               onPressed: () {
//                 // Implement camera connection logic here
//               },
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: const Color(0xFF4A4A4A),
//                 foregroundColor: Colors.white,
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//                 minimumSize: const Size.fromHeight(64),
//               ),
//               child: const Text(
//                 'Connect Camera',
//                 style: TextStyle(
//                   fontSize: 16,
//                   fontFamily: AppFonts.gilroySemiBold,
//                 ),
//               ),
//             ),
//           ),
//           const SizedBox(width: 12), // Space between buttons
//           Expanded(
//             child: ElevatedButton(
//               onPressed: () {
//                 // Implement view comments logic here
//               },
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: const Color(0xFF9CCC65),
//                 foregroundColor: Colors.white,
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//                 minimumSize: const Size.fromHeight(64),
//               ),
//               child: const Text(
//                 'View Comments',
//                 style: TextStyle(
//                   fontSize: 16,
//                   fontFamily: AppFonts.gilroySemiBold,
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildConnectCameraButton() {
//     // Implement your connect camera button here
//     return Container();
//   }

//   Widget _buildGalleryOverlay() {
//     return BackdropFilter(
//       filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
//       child: Container(
//         color: Colors.black.withOpacity(0.5),
//         child: SafeArea(
//           child: Column(
//             children: [
//               _buildGalleryHeader(),
//               Expanded(
//                 child: TabBarView(
//                   controller: _tabController,
//                   children: [
//                     _buildPhotosGrid(),
//                     _buildAlbumsGrid(),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildGalleryHeader() {
//     return Column(
//       children: [
//         Row(
//           mainAxisAlignment: MainAxisAlignment.spaceBetween,
//           children: [
//             IconButton(
//               icon: const Icon(Icons.close, color: Colors.white),
//               onPressed: () {
//                 setState(() {
//                   _showGallery = false;
//                 });
//               },
//             ),
//             const Text(
//               'Gallery',
//               style: TextStyle(
//                   color: Colors.white,
//                   fontSize: 20,
//                   fontWeight: FontWeight.bold),
//             ),
//             const SizedBox(width: 48), // To balance the close button
//           ],
//         ),
//         TabBar(
//           controller: _tabController,
//           tabs: const [
//             Tab(text: 'Photos'),
//             Tab(text: 'Albums'),
//           ],
//         ),
//       ],
//     );
//   }

//   Widget _buildPhotosGrid() {
//     if (_loading) {
//       return const Center(child: CircularProgressIndicator());
//     }
//     return GridView.builder(
//       gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//         crossAxisCount: 3,
//         mainAxisSpacing: 1.0,
//         crossAxisSpacing: 1.0,
//       ),
//       itemCount: _media.length,
//       itemBuilder: (context, index) {
//         return FadeInImage(
//           fit: BoxFit.cover,
//           placeholder: MemoryImage(kTransparentImage),
//           image: ThumbnailProvider(
//             mediumId: _media[index].id,
//             mediumType: _media[index].mediumType,
//             highQuality: true,
//           ),
//         );
//       },
//     );
//   }

//   Widget _buildAlbumsGrid() {
//     if (_loading) {
//       return const Center(child: CircularProgressIndicator());
//     }
//     return GridView.builder(
//       gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//         crossAxisCount: 2,
//         mainAxisSpacing: 1.0,
//         crossAxisSpacing: 1.0,
//       ),
//       itemCount: _albums.length,
//       itemBuilder: (context, index) {
//         return Column(
//           children: [
//             Expanded(
//               child: FadeInImage(
//                 fit: BoxFit.cover,
//                 placeholder: MemoryImage(kTransparentImage),
//                 image: AlbumThumbnailProvider(
//                   album: _albums[index],
//                   highQuality: true,
//                 ),
//               ),
//             ),
//             Padding(
//               padding: const EdgeInsets.all(8.0),
//               child: Text(
//                 _albums[index].name ?? 'Unnamed Album',
//                 style: const TextStyle(color: Colors.white),
//               ),
//             ),
//           ],
//         );
//       },
//     );
//   }

//   @override
//   void dispose() {
//     _tabController.dispose();
//     super.dispose();
//   }
// }
