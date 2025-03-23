import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:video_editor_2/domain/entities/file_format.dart';
import 'package:video_editor_2/video_editor.dart';
import 'package:pov/screens/creator/vision_upload_form.dart';
import 'package:pov/screens/creator/crop_screen.dart';
import 'package:pov/models/vision_request.dart';
import 'package:ffmpeg_kit_flutter_full/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_full/return_code.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:uuid/uuid.dart';

class VideoEditorScreen extends StatefulWidget {
  final XFile file;
  final VisionRequest? visionRequest;
  final bool isHighlight;

  const VideoEditorScreen({
    super.key,
    required this.file,
    this.visionRequest,
    this.isHighlight = false,
  });

  @override
  State<VideoEditorScreen> createState() => _VideoEditorScreenState();
}

class _VideoEditorScreenState extends State<VideoEditorScreen> {
  final _exportingProgress = ValueNotifier<double>(0.0);
  final _isExporting = ValueNotifier<bool>(false);
  final double height = 60;
  final _uuid = const Uuid();
  int cropGridViewerKey = 0;

  late final _controller = VideoEditorController.file(
    widget.file,
    minDuration: widget.isHighlight ? const Duration(seconds: 30) : const Duration(seconds: 1),
    maxDuration: widget.isHighlight ? const Duration(minutes: 3) : const Duration(hours: 10),
  );

  @override
  void initState() {
    super.initState();
    _controller.initialize(aspectRatio: 16 / 9).then((_) {
      if (mounted) {
        // Set initial trim values for highlights
        if (widget.isHighlight) {
          final duration = _controller.videoDuration;
          if (duration > const Duration(minutes: 3)) {
            try {
              _controller.updateTrim(0, const Duration(minutes: 3).inMilliseconds / duration.inMilliseconds);
            } catch (e) {
              print('Suppressing initial trim error: $e');
            }
          }
        }
        
        WidgetsBinding.instance.addPostFrameCallback((_) {
          setState(() {});
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (context) => CropScreen(controller: _controller, forceLandscape: true),
            ),
          );
        });
      }
    }).catchError((error) {
      print('Suppressing video duration error: $error');
      if (mounted) {
        Navigator.pop(context);
      }
    });
  }

  @override
  void dispose() {
    _exportingProgress.dispose();
    _isExporting.dispose();
    _controller.dispose();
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

  Future<void> _exportVideo() async {
    _isExporting.value = true;

    // Check trim duration for highlights
    if (widget.isHighlight) {
      try {
        final trimDuration = _controller.endTrim - _controller.startTrim;
        if (trimDuration < const Duration(seconds: 30)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Highlights must be at least 30 seconds long'),
              backgroundColor: Colors.red,
            ),
          );
          _isExporting.value = false;
          return;
        }
        if (trimDuration > const Duration(minutes: 3)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Highlights cannot be longer than 3 minutes'),
              backgroundColor: Colors.red,
            ),
          );
          _isExporting.value = false;
          return;
        }
      } catch (e) {
        print('Suppressing trim duration check error: $e');
      }
    }

    final videoConfig = _controller.createVideoFFmpegConfig();

    String tempVideoPath;
    String tempCoverPath;
    if (kIsWeb) {
      tempVideoPath = webOutputPath(VideoExportFormat.mp4);
      tempCoverPath = webOutputPath(CoverExportFormat.jpg);
    } else {
      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      tempVideoPath = path.join(tempDir.path, 'edited_$timestamp.mp4');
      tempCoverPath = path.join(tempDir.path, 'cover_$timestamp.jpg');
    }

    try {
      if (kIsWeb) {
        // Web export implementation
      } else {
        // Mobile export implementation
        final tempVideoFile = File(tempVideoPath);
        final tempCoverFile = File(tempCoverPath);
        if (await tempVideoFile.exists()) {
          await tempVideoFile.delete();
        }
        if (await tempCoverFile.exists()) {
          await tempCoverFile.delete();
        }

        // Ensure source file exists
        final sourceFile = File(widget.file.path);
        if (!await sourceFile.exists()) {
          throw Exception('Source video file not found at: ${widget.file.path}');
        }

        // Create FFmpeg command
        final ffmpegCommand = videoConfig.createExportCommand(
          inputPath: widget.file.path,
          outputPath: tempVideoPath,
          outputFormat: VideoExportFormat.mp4,
        );

        // Modify FFmpeg command to use maximum quality settings and maintain resolution
        final highQualityCommand = '$ffmpegCommand -c:v libx264 -preset slow -crf 18 -c:a aac -b:a 384k -vf "scale=trunc(iw/2)*2:trunc(ih/2)*2" -vsync 2';
        print('FFmpeg command: $highQualityCommand');

        // Export video
        final videoSession = await FFmpegKit.execute(highQualityCommand);
        final returnCode = await videoSession.getReturnCode();
        final logs = await videoSession.getLogs();
        
        print('FFmpeg logs:');
        for (final log in logs) {
          print(log.getMessage());
        }

        if (!ReturnCode.isSuccess(returnCode)) {
          throw Exception('FFmpeg video export failed with return code: ${returnCode?.getValue() ?? "unknown"}\nLogs: ${logs.map((l) => l.getMessage()).join("\n")}');
        }

        if (!await tempVideoFile.exists()) {
          throw Exception('FFmpeg did not create output file at: $tempVideoPath');
        }

        // Generate cover using video_thumbnail package
        final coverPath = await VideoThumbnail.thumbnailFile(
          video: tempVideoPath, // Use edited video for thumbnail
          thumbnailPath: tempCoverPath,
          imageFormat: ImageFormat.JPEG,
          maxHeight: 1024,
          quality: 100,
          timeMs: (_controller.selectedCoverVal?.timeMs ?? _controller.startTrim.inMilliseconds),
        );

        if (coverPath == null) {
          throw Exception('Failed to generate cover thumbnail');
        }

        // Move files to documents directory
        final permanentVideoPath = await _moveToDocuments(File(tempVideoPath));
        final permanentCoverPath = await _moveToDocuments(File(tempCoverPath));

        // Check if files were created successfully
        if (await File(permanentVideoPath).exists() && await File(permanentCoverPath).exists()) {
          if (mounted) {
            Navigator.pop(context, {
              'videoPath': permanentVideoPath,
              'thumbnailPath': permanentCoverPath,
            });
          }
        } else {
          throw Exception('Failed to create output files');
        }
      }
    } catch (e, stackTrace) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to export: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
      print('Error exporting: $e');
      print('Stack trace: $stackTrace');
    } finally {
      _isExporting.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      child: Scaffold(
        backgroundColor: Colors.black,
        body: _controller.initialized
            ? SafeArea(
                child: Stack(
                  children: [
                    Column(
                      children: [
                        _topNavBar(),
                        Expanded(
                          child: DefaultTabController(
                            length: 2,
                            child: Column(
                              children: [
                                Expanded(
                                  child: TabBarView(
                                    physics: const NeverScrollableScrollPhysics(),
                                    children: [
                                      Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          CropGridViewer.preview(
                                            key: ValueKey(cropGridViewerKey),
                                            controller: _controller,
                                          ),
                                          AnimatedBuilder(
                                            animation: _controller.video,
                                            builder: (_, __) => AnimatedOpacity(
                                              opacity: !_controller.isPlaying ? 1.0 : 0.0,
                                              duration: const Duration(seconds: 1),
                                              child: GestureDetector(
                                                onTap: _controller.video.play,
                                                child: Container(
                                                  width: 40,
                                                  height: 40,
                                                  decoration: const BoxDecoration(
                                                    color: Colors.white,
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: const Icon(
                                                    Icons.play_arrow,
                                                    color: Colors.black,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      CoverViewer(controller: _controller)
                                    ],
                                  ),
                                ),
                                Container(
                                  height: 200,
                                  margin: const EdgeInsets.only(top: 10),
                                  child: Column(
                                    children: [
                                      const TabBar(
                                        tabs: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Padding(
                                                padding: EdgeInsets.all(5),
                                                child: Icon(Icons.content_cut),
                                              ),
                                              Text('Trim')
                                            ],
                                          ),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Padding(
                                                padding: EdgeInsets.all(5),
                                                child: Icon(Icons.video_label),
                                              ),
                                              Text('Cover')
                                            ],
                                          ),
                                        ],
                                      ),
                                      Expanded(
                                        child: TabBarView(
                                          physics: const NeverScrollableScrollPhysics(),
                                          children: [
                                            Column(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: _trimSlider(),
                                            ),
                                            _coverSelection(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                ValueListenableBuilder(
                                  valueListenable: _isExporting,
                                  builder: (_, bool export, __) => AnimatedOpacity(
                                    opacity: export ? 1.0 : 0.0,
                                    duration: const Duration(seconds: 1),
                                    child: AlertDialog(
                                      title: ValueListenableBuilder(
                                        valueListenable: _exportingProgress,
                                        builder: (_, double value, __) => Text(
                                          "Exporting video ${(value * 100).ceil()}%",
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              ],
                            ),
                          ),
                        )
                      ],
                    )
                  ],
                ),
              )
            : const Center(child: CircularProgressIndicator()),
      ),
    );
  }

  Widget _topNavBar() {
    return SafeArea(
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            Expanded(
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.exit_to_app),
                tooltip: 'Leave editor',
              ),
            ),
            const VerticalDivider(endIndent: 22, indent: 22),
            Expanded(
              child: IconButton(
                onPressed: () => _controller.rotate90Degrees(RotateDirection.left),
                icon: const Icon(Icons.rotate_left),
                tooltip: 'Rotate unclockwise',
              ),
            ),
            Expanded(
              child: IconButton(
                onPressed: () => _controller.rotate90Degrees(RotateDirection.right),
                icon: const Icon(Icons.rotate_right),
                tooltip: 'Rotate clockwise',
              ),
            ),
            Expanded(
              child: IconButton(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (context) => CropScreen(controller: _controller),
                    ),
                  );

                  if (kIsWeb) {
                    setState(() => ++cropGridViewerKey);
                  }
                },
                icon: const Icon(Icons.crop),
                tooltip: 'Open crop screen',
              ),
            ),
            const VerticalDivider(endIndent: 22, indent: 22),
            Expanded(
              child: IconButton(
                onPressed: _exportVideo,
                icon: const Icon(Icons.check),
                tooltip: 'Export video',
              ),
            ),
          ],
        ),
      ),
    );
  }

  String formatter(Duration duration) => [
        duration.inMinutes.remainder(60).toString().padLeft(2, '0'),
        duration.inSeconds.remainder(60).toString().padLeft(2, '0')
      ].join(":");

  List<Widget> _trimSlider() {
    return [
      AnimatedBuilder(
        animation: Listenable.merge([
          _controller,
          _controller.video,
        ]),
        builder: (_, __) {
          final duration = _controller.videoDuration.inSeconds;
          final pos = _controller.trimPosition * duration;

          return Padding(
            padding: EdgeInsets.symmetric(horizontal: height / 4),
            child: Row(children: [
              if (pos.isFinite) Text(formatter(Duration(seconds: pos.toInt()))),
              const Expanded(child: SizedBox()),
              AnimatedOpacity(
                opacity: _controller.isTrimming ? 1.0 : 0.0,
                duration: const Duration(seconds: 1),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(formatter(_controller.startTrim)),
                  const SizedBox(width: 10),
                  Text(formatter(_controller.endTrim)),
                ]),
              ),
            ]),
          );
        },
      ),
      Container(
        width: MediaQuery.of(context).size.width,
        margin: EdgeInsets.symmetric(vertical: height / 4),
        child: TrimSlider(
          controller: _controller,
          height: height,
          horizontalMargin: height / 4,
          child: TrimTimeline(
            controller: _controller,
            padding: const EdgeInsets.only(top: 10),
          ),
        ),
      ),
      if (widget.isHighlight)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'Trim between 30 seconds and 3 minutes',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
        ),
    ];
  }

  Widget _coverSelection() {
    return SingleChildScrollView(
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(15),
          child: CoverSelection(
            controller: _controller,
            size: height + 10,
            quantity: 8,
            selectedCoverBuilder: (cover, size) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  cover,
                  Icon(
                    Icons.check_circle,
                    color: const CoverSelectionStyle().selectedBorderColor,
                  )
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  String _webPath(String prePath, FileFormat format) {
    final epoch = DateTime.now().millisecondsSinceEpoch;
    return '${prePath}_$epoch.${format.extension}';
  }

  String webOutputPath(FileFormat format) => _webPath('output', format);
} 