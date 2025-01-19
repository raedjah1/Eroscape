import 'dart:io';
import 'package:camerawesome/pigeon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:camerawesome/camerawesome_plugin.dart';
import 'package:pov/screens/creator/story_tree_page.dart';
import 'package:pov/screens/creator/vision_upload_form.dart';
import 'package:pov/widgets/buttons/SquaredIconTextButton.dart';
import 'package:pov/utils/google_drive_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:uuid/uuid.dart';
import 'package:pov/models/vision_request.dart';

class CreatorUploadVisionScreen extends StatefulWidget {
  final VisionRequest? visionRequest;

  const CreatorUploadVisionScreen({
    super.key,
    this.visionRequest,
  });

  @override
  _CreatorUploadVisionScreenState createState() =>
      _CreatorUploadVisionScreenState();
}

class _CreatorUploadVisionScreenState extends State<CreatorUploadVisionScreen> {
  bool _isRecording = false;
  final _uuid = const Uuid();

  Future<String> _moveToDocuments(File sourceFile) async {
    try {
      // Get the documents directory
      final documentsDir = await getApplicationDocumentsDirectory();
      final filename = '${_uuid.v4()}${path.extension(sourceFile.path)}';
      final destinationPath = path.join(documentsDir.path, 'visions', filename);

      // Create the visions directory if it doesn't exist
      final visionDir = Directory(path.join(documentsDir.path, 'visions'));
      if (!await visionDir.exists()) {
        await visionDir.create(recursive: true);
      }

      // Copy the file to the new location
      final newFile = await sourceFile.copy(destinationPath);
      
      // Delete the original file from temp directory
      await sourceFile.delete();
      
      return newFile.path;
    } catch (e) {
      print('Error moving file to documents: $e');
      return sourceFile.path;
    }
  }

  Future<void> _pickVideoFromGallery() async {
    final pickedFile = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (pickedFile != null) {
      final permanentPath = await _moveToDocuments(File(pickedFile.path));
      _uploadVision(videoFile: File(permanentPath));
    }
  }

  Future<void> _pickVideoFromGoogleDrive() async {
    final fileInfo = await GoogleDrivePicker.pickFileAndGetDownloadUrl(context);
    
    if (fileInfo != null) {
      setState(() {});
      _uploadVision(googleDriveFileInfo: fileInfo);
    }
  }

  void _uploadVision(
      {File? videoFile, Map<String, dynamic>? googleDriveFileInfo}) async {
    String videoPath = videoFile?.path ?? googleDriveFileInfo?['downloadUrl'];
    String? thumbnailUrl = googleDriveFileInfo?['thumbnailUrl'];

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VisionUploadForm(
            videoPath: videoPath,
            thumbnailUrl: thumbnailUrl,
            isGoogleDrive: googleDriveFileInfo != null,
            googleDriveFileId: googleDriveFileInfo?['id'],
            visionRequest: widget.visionRequest),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: CameraAwesomeBuilder.awesome(
          saveConfig: SaveConfig.video(
            videoOptions: VideoOptions(
                enableAudio: true, quality: VideoRecordingQuality.highest),
          ),
          bottomActionsBuilder: (state) => AwesomeBottomActions(
            state: state,
            left: _isRecording ? null : Container(),
            right: Container(),
          ),
          sensorConfig:
              SensorConfig.single(sensor: Sensor.position(SensorPosition.back), aspectRatio: CameraAspectRatios.ratio_16_9),
          theme: AwesomeTheme(bottomActionsBackgroundColor: Colors.transparent),
          onMediaCaptureEvent: (event) async {
            print('Event status: ${event.status}');
            
            if (event.status == MediaCaptureStatus.capturing && event.isVideo) {
              setState(() => _isRecording = true);
              print('Started recording video');
            } else if (event.status == MediaCaptureStatus.success && event.isVideo) {
              setState(() => _isRecording = false);
              print('Finished recording video');
              event.captureRequest.when(
                single: (single) async {
                  if (single.file != null) {
                    final permanentPath = await _moveToDocuments(File(single.file!.path));
                    print('Uploading video from path: $permanentPath');
                    _uploadVision(videoFile: File(permanentPath));
                  } else {
                    print('Error: Captured file is null');
                  }
                },
                multiple: (_) {
                  print('Multiple capture not supported');
                },
              );
            } else if (event.status == MediaCaptureStatus.failure) {
              setState(() => _isRecording = false);
              print('Failed to capture video: ${event.exception}');
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Failed to capture video: ${event.exception}')),
              );
            } else {
              print('Unhandled event: ${event.status}, isPicture: ${event.isPicture}, isVideo: ${event.isVideo}');
            }
          },
          previewFit: CameraPreviewFit.cover,
          previewAlignment: Alignment.center,
          enablePhysicalButton: false,
          middleContentBuilder: (state) {
            return Stack(
              children: [
                Positioned.fill(
                  child: state.when(
                    onPreparingCamera: (_) =>
                        const Center(child: CircularProgressIndicator()),
                    onPhotoMode: (_) => const SizedBox.shrink(),
                    onVideoMode: (videoState) => const SizedBox.shrink(),
                    onVideoRecordingMode: (videoState) =>
                        const SizedBox.shrink(),
                  ),
                ),
                if (!_isRecording)
                  Positioned(
                    bottom: 20,
                    right: 20,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        SquareIconTextButton(
                          icon: SvgPicture.asset(
                              'assets/icons/creator/create_vision_interactive.svg'),
                          text: 'Interactive',
                          color: Theme.of(context).primaryColor,
                          onPressed: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => StoryTreePage(visionRequest: widget.visionRequest)),
                            );
                          },
                        ),
                        const SizedBox(height: 24),
                        SquareIconTextButton(
                          icon: const Icon(Icons.photo_library),
                          text: 'Gallery',
                          onPressed: _pickVideoFromGallery,
                        ),
                        const SizedBox(height: 24),
                        SquareIconTextButton(
                          icon: const Icon(Icons.cloud_queue),
                          text: 'Drive',
                          onPressed: _pickVideoFromGoogleDrive,
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
