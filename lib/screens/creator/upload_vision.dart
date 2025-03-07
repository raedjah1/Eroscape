import 'dart:io';
import 'package:camerawesome/pigeon.dart';
import 'package:ffmpeg_kit_flutter_full/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_full/return_code.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:camerawesome/camerawesome_plugin.dart';
import 'package:pov/screens/creator/story_tree_page.dart';
import 'package:pov/screens/creator/video_editor_screen.dart';
import 'package:pov/screens/creator/vision_upload_form.dart';
import 'package:pov/widgets/buttons/SquaredIconTextButton.dart';
import 'package:pov/utils/google_drive_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:uuid/uuid.dart';
import 'package:pov/models/vision_request.dart';
import 'package:video_player/video_player.dart';
import 'dart:async';
import 'package:file_picker/file_picker.dart';

class CreatorUploadVisionScreen extends StatefulWidget {
  final VisionRequest? visionRequest;
  final bool isHighlight;

  const CreatorUploadVisionScreen({
    super.key,
    this.visionRequest,
    this.isHighlight = false,
  });

  @override
  _CreatorUploadVisionScreenState createState() =>
      _CreatorUploadVisionScreenState();
}

class _CreatorUploadVisionScreenState extends State<CreatorUploadVisionScreen> {
  bool _isRecording = false;
  final _uuid = const Uuid();
  Duration _recordingDuration = Duration.zero;
  Timer? _recordingTimer;
  Timer? _autoStopTimer;

  @override
  void dispose() {
    _recordingTimer?.cancel();
    _autoStopTimer?.cancel();
    super.dispose();
  }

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
    try {
      // Show loading dialog after picking a video
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 16),
                      Text(
                        'Loading video...',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
        
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.video,
        allowMultiple: false,
        allowCompression: false,
        withData: false,
        dialogTitle: 'Select a video',
      );
      
      if (result != null && result.files.single.path != null) {
        final videoFile = File(result.files.single.path!);
        
        // Move file to documents directory
        final permanentPath = videoFile.path;
        print('Permanent path: ' + permanentPath);
        
        // Check video duration if this is a highlight
        if (widget.isHighlight) {
          final videoInfo = await VideoPlayerController.file(videoFile);
          await videoInfo.initialize();
          final duration = videoInfo.value.duration;
          await videoInfo.dispose();
          
          if (duration.inSeconds < 15 || duration.inSeconds > 180) {
            if (mounted) {
              Navigator.pop(context); // Close the loading dialog
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Highlights must be between 15 seconds and 3 minutes long'),
                  backgroundColor: Colors.red,
                ),
              );
            }
            return;
          }
        }
        
        if (mounted) {
          Navigator.pop(context); // Close the loading dialog
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => VisionUploadForm(
                videoPath: permanentPath,
                visionRequest: widget.visionRequest,
                isHighlight: widget.isHighlight,
              ),
            ),
          );
        }
      } else {
        Navigator.pop(context); // Close the loading dialog
      }
    } catch (e) {
      // Close any open dialogs
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
      
      print('Error picking video: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error selecting video: $e')),
      );
    }
  }

  Future<void> _pickVideoFromGoogleDrive() async {
    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(
                      'Loading from Google Drive...',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );

      final fileInfo = await GoogleDrivePicker.pickFileAndGetDownloadUrl(context);
      
      // Close loading dialog
      if (mounted) {
        Navigator.pop(context);
      }
      
      if (fileInfo != null && fileInfo['downloadUrl'] != null) {
        // Check duration for highlights
        if (widget.isHighlight && fileInfo['durationMillis'] != null) {
          final durationInSeconds = (fileInfo['durationMillis'] as int) ~/ 1000;
          if (durationInSeconds < 15 || durationInSeconds > 180) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Highlights must be between 15 seconds and 3 minutes long'),
                  backgroundColor: Colors.red,
                ),
              );
            }
            return;
          }
        }
        
        setState(() {});
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => VisionUploadForm(
              videoPath: "${fileInfo['downloadUrl']}&alt=media",
              thumbnailUrl: fileInfo['thumbnailUrl'],
              isGoogleDrive: true,
              googleDriveFileId: fileInfo['id'],
              authToken: fileInfo['auth_token'],
              visionRequest: widget.visionRequest,
              width: fileInfo['width'],
              height: fileInfo['height'],
              durationMillis: fileInfo['durationMillis'],
              isHighlight: widget.isHighlight,
            ),
          ),
        );
      }
    } catch (e) {
      // Close loading dialog
      if (mounted) {
        Navigator.pop(context);
      }
      
      print('Error picking from Google Drive: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading from Google Drive: $e')),
      );
    }
  }

  void _openVideoEditor(XFile videoFile) async {
    // Move to documents first to ensure file persistence
    final permanentPath = videoFile.path;
    
    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => VisionUploadForm(
            videoPath: permanentPath,
            visionRequest: widget.visionRequest,
            isHighlight: widget.isHighlight,
          ),
        ),
      );
    }
  }

  void _uploadVision(
      {File? videoFile, Map<String, dynamic>? googleDriveFileInfo}) async {
    String videoPath = videoFile?.path ?? googleDriveFileInfo?['downloadUrl'];
    String? thumbnailUrl = googleDriveFileInfo?['thumbnailUrl'];

    if (videoFile != null) {
      // Move to documents only after editing
      final permanentPath = await _moveToDocuments(videoFile);
      _openVideoEditor(XFile(permanentPath));
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => VisionUploadForm(
              videoPath: videoPath,
              thumbnailUrl: thumbnailUrl,
              isGoogleDrive: googleDriveFileInfo != null,
              googleDriveFileId: googleDriveFileInfo?['id'],
              authToken: googleDriveFileInfo?['auth_token'],
              visionRequest: widget.visionRequest,
              isHighlight: widget.isHighlight,
            ),
        ),
      );
    }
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
        child: Stack(
          children: [
            CameraAwesomeBuilder.awesome(
              saveConfig: SaveConfig.video(
                videoOptions: VideoOptions(
                    enableAudio: true, 
                    quality: VideoRecordingQuality.highest,
                ),
              ),
              bottomActionsBuilder: (state) {
                // Set up auto-stop timer for highlights when recording starts
                if (widget.isHighlight) {
                  state.when(
                    onPreparingCamera: (_) {},
                    onPhotoMode: (_) {},
                    onVideoMode: (_) {},
                    onVideoRecordingMode: (mode) {
                      // Create a new timer for 3 minutes (180 seconds)
                      _autoStopTimer ??= Timer(const Duration(seconds: 180), () async {
                        await mode.stopRecording();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Highlight recording automatically stopped at 3 minutes.'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        print("Highlight recording automatically stopped at 3 minutes.");
                      });
                    },
                  );
                }
                return AwesomeBottomActions(
                  state: state,
                  left: _isRecording ? null : Container(),
                  right: Container(),
                );
              },
              sensorConfig:
                  SensorConfig.single(sensor: Sensor.position(SensorPosition.back), aspectRatio: CameraAspectRatios.ratio_16_9),
              theme: AwesomeTheme(bottomActionsBackgroundColor: Colors.transparent),
              onMediaCaptureEvent: (event) async {
                print('Event status: ${event.status}');
                
                if (event.status == MediaCaptureStatus.capturing && event.isVideo) {
                  setState(() {
                    _isRecording = true;
                    _recordingDuration = Duration.zero;
                  });
                  _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
                    setState(() {
                      _recordingDuration += const Duration(seconds: 1);
                    });
                  });
                  print('Started recording video');
                } else if (event.status == MediaCaptureStatus.success && event.isVideo) {
                  _recordingTimer?.cancel();
                  
                  if (_autoStopTimer != null) {
                    _autoStopTimer?.cancel();
                  }

                  _autoStopTimer = null;
                  
                  setState(() {
                    _isRecording = false;
                    _recordingDuration = Duration.zero;
                  });
                  print('Finished recording video');
                  event.captureRequest.when(
                    single: (single) async {
                      if (single.file != null) {
                        final videoFile = File(single.file!.path);
                        if (await videoFile.exists()) {
                          print('Video file exists at path: ${videoFile.path}');
                          // Move to documents first to ensure file persistence
                          final permanentPath = await _moveToDocuments(videoFile);
                          print('Moved video to permanent path: $permanentPath');
                          if (mounted) {
                            // Get video duration
                            final videoInfo = VideoPlayerController.file(File(permanentPath));
                            await videoInfo.initialize();
                            final duration = videoInfo.value.duration;
                            await videoInfo.dispose();

                            int minDuration = widget.isHighlight ? 15 : 30;

                            if (duration.inSeconds < minDuration) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Video must be at least $minDuration seconds long'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              // Delete the short video
                              await File(permanentPath).delete();
                              return;
                            }
                            
                            _openVideoEditor(XFile(permanentPath));
                          }
                        } else {
                          print('Error: Video file does not exist at path: ${single.file!.path}');
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Error: Recorded video file not found'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      } else {
                        print('Error: Captured file is null');
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Error: Failed to capture video'),
                            backgroundColor: Colors.red,
                          ),
                        );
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
                    if (_isRecording)
                      Positioned(
                        bottom: 0,  
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Text(
                              '${_recordingDuration.inMinutes.toString().padLeft(2, '0')}:${(_recordingDuration.inSeconds % 60).toString().padLeft(2, '0')}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (!_isRecording) ...[
                      if (widget.isHighlight)
                        Positioned(
                          top: 20,
                          left: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            color: Colors.black54,
                            child: const Text(
                              'Highlights are limited from 15 seconds to 3 minutes',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        bottom: 20,
                        right: 20,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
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
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
