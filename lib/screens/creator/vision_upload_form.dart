import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pov/models/story_node.dart';
import 'package:pov/models/vision_request.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/screens/spectator_screens/interactive_story_page.dart';
import 'package:pov/screens/spectator_screens/watch_vision_screen.dart';
import 'package:pov/services/vision_upload_queue_service.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/widgets/form/UploadImageItem.dart';
import 'package:pov/widgets/hashtag/HashtagSection.dart';
import 'package:provider/provider.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:pov/models/draft_vision.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:hive/hive.dart';
import 'package:pov/screens/creator/story_tree_page.dart';
import 'package:pov/utils/google_drive_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:ffmpeg_kit_flutter_full/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_full/return_code.dart';
import 'package:ffmpeg_kit_flutter_full/session.dart';
import 'package:uuid/uuid.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class VisionUploadForm extends StatefulWidget {
  final String? videoPath;
  final String? thumbnailUrl;
  final String? thumbnailPath;
  final bool isGoogleDrive;
  final List<StoryNode>? storyNodes;
  final String? googleDriveFileId;
  final VisionRequest? visionRequest;
  final String? authToken;
  final String? width;
  final String? height;
  final String? durationMillis;
  final bool isHighlight;

  const VisionUploadForm({
    super.key,
    this.videoPath,
    this.thumbnailUrl,
    this.thumbnailPath,
    this.isGoogleDrive = false,
    this.storyNodes,
    this.googleDriveFileId,
    this.visionRequest,
    this.authToken,
    this.width,
    this.height,
    this.durationMillis,
    this.isHighlight = false,
  });

  @override
  _VisionUploadFormState createState() => _VisionUploadFormState();
}

class _VisionUploadFormState extends State<VisionUploadForm> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final List<String> _hashtags = [];
  String? _priceError;
  Future<String?>? _thumbnailFuture;

  String _selectedAspectRatio = '16:9';
  String _selectedStereoMapping = 'Normal';
  String _selectedResolution = '2160p';
  String _selectedAccessType = 'free';
  bool _isHighlight = false;
  File? _thumbnail;
  String? _thumbnailUrl;
  DateTime _eventDateTime = DateTime.now();
  String _postTime = 'Immediately';
  bool _isGeneratingPreview = false;
  bool _previewGenerationFailed = false;
  String? _previewPath;
  Session? _currentSession;

  @override
  void initState() {
    super.initState();
    if (widget.thumbnailPath != null) {
      setState(() {
        _thumbnail = File(widget.thumbnailPath!);
      });
    } else if (widget.videoPath != null) {
      _generateAndSetDefaultThumbnail();
    }

    if (widget.thumbnailUrl == null) {
      _thumbnailFuture = _generateThumbnail();
    }

    _isHighlight = widget.isHighlight;
    
    // Pre-fill from vision request if it exists
    if (widget.visionRequest != null) {
      _titleController.text = widget.visionRequest!.title;
      _descriptionController.text = widget.visionRequest!.description;
      
      // Add hashtags if available, limited to 5
      List<String> allHashtags = [];
      
      if (widget.visionRequest!.title.contains('#')) {
        final hashtags = _extractHashtags(widget.visionRequest!.title);
        allHashtags.addAll(hashtags);
      }
      
      if (widget.visionRequest!.description.contains('#')) {
        final hashtags = _extractHashtags(widget.visionRequest!.description);
        allHashtags.addAll(hashtags);
      }
      
      // Take unique hashtags, limited to 5
      final uniqueHashtags = allHashtags.toSet().toList();
      _hashtags.addAll(uniqueHashtags.take(5));
    }
    
    _loadDraftData();
    _checkAndGeneratePreview();
    _setInitialResolution();
  }

  List<String> _extractHashtags(String text) {
    final RegExp hashtagRegExp = RegExp(r'\B#([a-zA-Z0-9]+)\b');
    final matches = hashtagRegExp.allMatches(text);
    return matches.map((match) => match.group(1)!).toList();
  }

  void _setInitialResolution() {
    if (widget.height != null) {
      final height = int.tryParse(widget.height!) ?? 0;
      // Find closest resolution
      if (height <= 1080) {
        _selectedResolution = '1080p';
      } else if (height <= 2160) {
        _selectedResolution = '2160p';
      } else {
        _selectedResolution = '4320p';
      }
    }
  }

  Future<void> _generateAndSetDefaultThumbnail() async {
    try {
      final thumbnailPath = await VideoThumbnail.thumbnailFile(
        video: widget.videoPath!,
        imageFormat: ImageFormat.JPEG,
        maxHeight: 256,
        quality: 75,
      );

      if (thumbnailPath != null && mounted) {
        setState(() {
          _thumbnail = File(thumbnailPath);
        });
      }
    } catch (e) {
      print('Error generating default thumbnail: $e');
    }
  }

  Future<void> _loadDraftData() async {
    // Pre-fill from vision request if it exists
    if (widget.visionRequest != null) {
      setState(() {
        _titleController.text = widget.visionRequest!.title;
        _descriptionController.text = widget.visionRequest!.description;
      });
    }

    // Otherwise load from draft if exists
    if (widget.videoPath != null || widget.googleDriveFileId != null) {
      final box = await Hive.openBox<DraftVision>('draft_visions');
      final drafts = box.values
          .where((draft) =>
              (widget.videoPath != null &&
                  draft.videoPath == widget.videoPath) ||
              (widget.googleDriveFileId != null &&
                  draft.googleDriveFileId == widget.googleDriveFileId))
          .toList();

      if (drafts.isNotEmpty) {
        final draft = drafts.first;
        print('Loading draft data: ${draft.toJson()}');
        setState(() {
          _titleController.text = draft.title;
          _descriptionController.text = draft.description;
          _hashtags.clear();
          _hashtags.addAll(draft.hashtags);
          _selectedAspectRatio = draft.aspectRatio;
          _selectedStereoMapping = draft.stereoMapping;
          _selectedResolution = draft.maxResolution;
          _selectedAccessType = draft.accessType;
          _isHighlight = draft.isHighlight;

          if (draft.thumbnailPath.isNotEmpty) {
            _thumbnail = File(draft.thumbnailPath);
          }
        });
      }
    }
  }

  Future<void> _checkAndGeneratePreview() async {
    if (widget.width == null || widget.height == null) return;

    final width = int.tryParse(widget.width!) ?? 0;
    final height = int.tryParse(widget.height!) ?? 0;
    debugPrint('Checking video dimensions - width: $width, height: $height');

    if (width > 3840 || height > 2160) {
      setState(() {
        _isGeneratingPreview = true;
      });

      try {
        final tempDir = await getTemporaryDirectory();
        final uuid = const Uuid();
        final outputPath = path.join(tempDir.path, '${uuid.v4()}_preview.mp4');

        // Build FFmpeg command with headers if needed
        String command;
        if (widget.isGoogleDrive && widget.authToken != null) {
          // For Google Drive videos, include Authorization header
          command = '-headers "Authorization: Bearer ${widget.authToken}\r\n" '
              '-i "${widget.videoPath}" -t 5 '
              '-c:v h264_videotoolbox -preset ultrafast '
              '-vf "scale=2160:trunc(ow/a/2)*2" '
              '-b:v 8M -maxrate 10M -bufsize 10M '
              '-movflags +faststart '
              '-pix_fmt yuv420p '
              '-c:a aac -b:a 192k '
              '-progress pipe:1 '
              '"$outputPath"';
        } else {
          // For local files or other sources
          command = '-i "${widget.videoPath}" -t 5 '
              '-c:v h264_videotoolbox -preset ultrafast '
              '-vf "scale=2160:trunc(ow/a/2)*2" '
              '-b:v 8M -maxrate 10M -bufsize 10M '
              '-movflags +faststart '
              '-pix_fmt yuv420p '
              '-c:a aac -b:a 192k '
              '-progress pipe:1 '
              '"$outputPath"';
        }

        debugPrint('Executing FFmpeg command: $command');
        
        // Create completer to handle async completion
        final completer = Completer<bool>();
        
        // Execute FFmpeg asynchronously with callbacks
        _currentSession = await FFmpegKit.executeAsync(
          command,
          (session) async {
            final returnCode = await session.getReturnCode();
            
            if (ReturnCode.isSuccess(returnCode)) {
              final previewFile = File(outputPath);
              if (await previewFile.exists() && await previewFile.length() > 0) {
                if (mounted) {
                  setState(() {
                    _previewPath = outputPath;
                  });
                }
                completer.complete(true);
              } else {
                debugPrint('Preview file is empty or does not exist');
                if (await previewFile.exists()) {
                  await previewFile.delete();
                }
                completer.complete(false);
              }
            } else {
              completer.complete(false);
            }
          },
          (log) {
            // Real-time log output
            debugPrint('FFmpeg: ${log.getMessage()}');
          },
          (statistics) {
            // Real-time progress updates
            if (statistics.getTime() != null) {
              debugPrint('Progress: ${statistics.getTime()}ms');
            }
          },
        );

        // Wait for completion
        final success = await completer.future;
        
        if (!success) {
          final logs = await _currentSession?.getAllLogs();
          final logMessages = logs?.map((log) => log.getMessage()).join('\n');
          debugPrint('Failed to generate preview. FFmpeg logs:');
          debugPrint(logMessages);
          
          final failStackTrace = await _currentSession?.getFailStackTrace();
          if (failStackTrace != null) {
            debugPrint('Failure stack trace:');
            debugPrint(failStackTrace);
          }

          // Clean up failed output file if it exists
          if (await File(outputPath).exists()) {
            await File(outputPath).delete();
          }

          if (mounted) {
            setState(() {
              _previewGenerationFailed = true;
            });
          }
        } else {
          debugPrint('Successfully generated preview');
          final previewFile = File(outputPath);
          debugPrint('Preview file size: ${await previewFile.length()} bytes');
        }
      } catch (e, stack) {
        debugPrint('Error generating preview: $e');
        debugPrint('Stack trace: $stack');
        
        if (mounted) {
          setState(() {
            _previewGenerationFailed = true;
          });
        }
      }

      if (mounted) {
        setState(() {
          _isGeneratingPreview = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    
    // Cancel any ongoing FFmpeg session and clean up
    if (_currentSession != null) {
      debugPrint('Cancelling ongoing FFmpeg session');
      _currentSession?.cancel().then((_) async {
        // Wait a brief moment for the session to fully cancel
        await Future.delayed(const Duration(milliseconds: 100));
        
        // Clean up preview file
        if (_previewPath != null) {
          try {
            final file = File(_previewPath!);
            if (await file.exists()) {
              await file.delete();
              debugPrint('Successfully deleted preview file: $_previewPath');
            }
          } catch (e) {
            debugPrint('Error deleting preview file: $e');
          }
        }
      });
    }

    if (_previewPath != null) {
      try {
        File(_previewPath!).delete()
            .then((_) => debugPrint('Successfully deleted preview file: $_previewPath'))
            .catchError((e) => debugPrint('Error deleting preview file: $e'));
      } catch (e) {
        debugPrint('Error attempting to delete preview file: $e');
      }
    }
    
    super.dispose();
  }

  Future<void> _uploadForm() async {
    // Validate title and description
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a title'))
      );
      return;
    }

    if (_descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a description'))
      );
      return;
    }

    // Validate hashtags (limit to 5)
    if (_hashtags.length > 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maximum 5 hashtags allowed'))
      );
      return;
    }

    // Validate PPV price if pay-per-view is enabled
    if (_selectedAccessType == 'pay-per-view') {
      double? price = double.tryParse(_priceController.text);
      if (price == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a valid price'))
        );
        return;
      }

      if (price > 10000) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Price cannot exceed 10 000'))
        );
        return;
      }
    }
    
    try {
      // If we have a thumbnail URL but no local file, download it first
      if (_thumbnail == null && widget.thumbnailUrl != null) {
        setState(() {
          _isGeneratingPreview = true;  // Reuse loading state
        });

        try {
          final tempDir = await getTemporaryDirectory();
          final uuid = const Uuid();
          final thumbnailPath = path.join(tempDir.path, '${uuid.v4()}_thumbnail.jpg');
          
          final client = HttpClient();
          final request = await client.getUrl(Uri.parse(widget.thumbnailUrl!));
          if (widget.isGoogleDrive && widget.authToken != null) {
            request.headers.add('Authorization', 'Bearer ${widget.authToken}');
          }
          final response = await request.close();
          
          if (response.statusCode == 200) {
            final file = File(thumbnailPath);
            await response.pipe(file.openWrite());
            setState(() {
              _thumbnail = file;
            });
          } else {
            throw Exception('Failed to download thumbnail: ${response.statusCode}');
          }
        } catch (e) {
          debugPrint('Error downloading thumbnail: $e');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error downloading thumbnail: ${e.toString()}')),
          );
          return;
        } finally {
          setState(() {
            _isGeneratingPreview = false;
          });
        }
      }

      if (_thumbnail == null) {
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: const Text('Error'),
              content: const Text('Thumbnail is required'),
              actions: [TextButton(child: const Text('OK'), onPressed: () => Navigator.of(context).pop())],
            );
          },
        );

        return;
      }

      debugPrint('Uploading vision with thumbnail: ${_thumbnail?.path}');
      debugPrint('Uploading vision with stereomapping: ${_selectedStereoMapping}');

      final task = VisionUploadTask(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        videoFile: widget.videoPath != null && !widget.isGoogleDrive ? File(widget.videoPath!) : null,
        thumbnailFile: _thumbnail,
        title: _titleController.text,
        description: _descriptionController.text,
        hashtags: _hashtags,
        isLive: false,
        isHighlight: _isHighlight,
        aspectRatio: _selectedAspectRatio,
        stereoMapping: _selectedStereoMapping,
        maxResolution: _selectedResolution,
        accessType: _selectedAccessType,
        priceCredits: _selectedAccessType == 'pay-per-view' && _priceController.text.isNotEmpty 
            ? double.tryParse(_priceController.text) 
            : null,
        storyNodes: widget.storyNodes,
        visionRequest: widget.visionRequest,
        googleDriveUrl: widget.isGoogleDrive ? widget.videoPath : null,
        googleDriveAuthToken: widget.isGoogleDrive ? widget.authToken : null,
      );

      final visionUploadQueueService =
          Provider.of<VisionUploadQueueService>(context, listen: false);
      await visionUploadQueueService.addToQueue(task);

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text('Vision Upload'),
            content:
                const Text('Your vision has been added to the upload queue.'),
            actions: [
              TextButton(
                child: const Text('OK'),
                onPressed: () {
                  Navigator.of(context).pop(); // Close the dialog
                 // Navigator.of(context).pop(); // Go back to previous screen
                },
              ),
            ],
          );
        },
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error adding vision to upload queue: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _saveDraft() async {
    try {
      final draft = DraftVision(
        title: _titleController.text,
        description: _descriptionController.text,
        thumbnailPath: _thumbnail?.path ?? widget.thumbnailUrl ?? '',
        videoPath: widget.videoPath ?? '',
        hashtags: _hashtags,
        isHighlight: _isHighlight,
        aspectRatio: _selectedAspectRatio,
        stereoMapping: _selectedStereoMapping,
        maxResolution: _selectedResolution,
        accessType: _selectedAccessType,
        createdAt: DateTime.now(),
        isGoogleDrive: widget.isGoogleDrive,
        googleDriveFileId: widget.googleDriveFileId,
        storyNodes: widget.storyNodes,
      );

      final box = await Hive.openBox<DraftVision>('draft_visions');

      // Check if we're editing an existing draft
      final existingDrafts =
          box.values.where((d) => d.videoPath == widget.videoPath).toList();
      if (existingDrafts.isNotEmpty) {
        // Update existing draft
        await existingDrafts.first.delete();
      }

      // Save the draft
      await box.add(draft);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Draft saved successfully')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving draft: ${e.toString()}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back,
              color: Theme.of(context).colorScheme.onSurface),
          onPressed: () => Navigator.of(context).pop(),
        ),
        toolbarHeight: 100,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 8),
            Text(
              'Upload a Vision',
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontFamily: AppFonts.gilroyBold),
            ),
            const SizedBox(height: 8),
            Text(
              "Let's get creative!",
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                fontFamily: AppFonts.gilroyMedium,
                fontSize: Theme.of(context).textTheme.bodyLarge?.fontSize,
              ),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_isHighlight) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    SvgPicture.asset(
                      'assets/icons/nav_highlights.svg',
                      colorFilter: ColorFilter.mode(
                        Theme.of(context).colorScheme.primary,
                        BlendMode.srcIn,
                      ),
                      width: 40,
                      height: 40,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Creating a Highlight',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontFamily: AppFonts.gilroyBold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Highlights are short clips that showcase your best moments!',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontFamily: AppFonts.gilroyMedium,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            Text(
              'Title',
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontFamily: AppFonts.gilroyMedium),
            ),
            const SizedBox(height: 8),
            _buildTextField(
                "What should we call your Vision ?", _titleController, readOnly: widget.visionRequest != null),
            const SizedBox(height: 16),
            Text(
              'Description',
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontFamily: AppFonts.gilroyMedium),
            ),
            const SizedBox(height: 8),
            _buildTextField("Give us a short description about your Vision",
                _descriptionController,
                multiline: true,
                readOnly: widget.visionRequest != null),
            const SizedBox(height: 16),
            if (widget.visionRequest != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Theme.of(context).colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'You are uploading a Vision for a request. Some fields have been pre-filled for you.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 14,
                          fontFamily: 'GilroyMedium',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            _buildVisionRequestCard(),
            const SizedBox(height: 16),
            _buildHashtagSection(),
            const SizedBox(height: 16),
            _buildAspectRatioSelector(),
            const SizedBox(height: 16),
            _buildStereoMappingSelector(),
            const SizedBox(height: 16),
            _buildVideoStyleSelector(),
            const SizedBox(height: 16),
            if (widget.visionRequest == null)
              _buildAccessTypeSelector(),
            const SizedBox(height: 16),
            if (widget.storyNodes == null)
              Text(
                'Preview',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontFamily: AppFonts.gilroyMedium,
                ),
              ),
            if (widget.videoPath != null && widget.storyNodes == null)
              const SizedBox(height: 16),
            if (widget.videoPath != null && widget.storyNodes == null)
              _buildVideoPreview(),
            if (widget.storyNodes != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildPreviewInteractiveStory(),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 62,
                    child: TextButton.icon(
                      onPressed: () async {
                        final updatedNodes = await Navigator.push<List<StoryNode>>(
                          context,
                          MaterialPageRoute(
                            builder: (context) => StoryTreePage(
                              existingStoryNodes: widget.storyNodes,
                              visionRequest: widget.visionRequest,
                            ),
                          ),
                        );
                        if (updatedNodes != null) {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => VisionUploadForm(
                                videoPath: widget.videoPath,
                                thumbnailUrl: widget.thumbnailUrl,
                                thumbnailPath: widget.thumbnailPath,
                                isGoogleDrive: widget.isGoogleDrive,
                                storyNodes: updatedNodes,
                                googleDriveFileId: widget.googleDriveFileId,
                                visionRequest: widget.visionRequest,
                                authToken: widget.authToken,
                              ),
                            ),
                          );
                        }
                      },
                      style: TextButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: EdgeInsets.zero,
                      ),
                      icon: const Icon(Icons.edit, color: Colors.white),
                      label: const Text(
                        'Edit Interactive Story',
                        style: TextStyle(
                          fontFamily: AppFonts.gilroyBold,
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 16),
            UploadImageItem(
              label: 'Thumbnail',
              onImageSelected: (File? image, String? thumbnailUrl) {
                setState(() {
                  if (image != null) {
                    _thumbnail = image;
                  } else if (thumbnailUrl != null) {
                    _thumbnailUrl = thumbnailUrl;
                  }
                });
              },
              defaultThumbnailUrl: _thumbnail?.path ?? widget.thumbnailPath ?? widget.thumbnailUrl,
              isDefaultThumbnailLocalFile: _thumbnail != null || widget.thumbnailPath != null,
            ),
            if (_postTime == 'Schedule')
              Column(
                children: [
                  const SizedBox(height: 16),
                  _buildDateTimePicker(),
                ],
              ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 62,
              child: ElevatedButton(
                onPressed: _uploadForm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shadowColor: Colors.black.withOpacity(0.25),
                  elevation: 4,
                ),
                child: const Text(
                  'Continue',
                  style: TextStyle(
                    fontFamily: 'GilroyBold',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 62,
              child: OutlinedButton(
                onPressed: _saveDraft,
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.primary,
                    width: 2,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: Text(
                  'Save as Draft',
                  style: TextStyle(
                    fontFamily: 'GilroyBold',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 36)
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller,
      {bool multiline = false, bool readOnly = false}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF343434),
        borderRadius: BorderRadius.circular(8),
      ),
      child: TextFormField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        readOnly: readOnly,
        decoration: InputDecoration(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          border: InputBorder.none,
          hintText: label,
          hintStyle: TextStyle(
            fontFamily: 'GilroyMedium',
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.45),
          ),
        ),
        maxLines: multiline ? null : 1,
        minLines: multiline ? 3 : 1,
      ),
    );
  }

  Widget _buildVisionRequestCard() {
    if (widget.visionRequest == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A2A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.videocam_outlined,
                color: Theme.of(context).colorScheme.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Text(
                'Vision Request',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontFamily: 'GilroyBold',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            widget.visionRequest!.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontFamily: 'GilroyBold',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.visionRequest!.description,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontFamily: 'GilroyMedium',
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: widget.visionRequest!.statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  widget.visionRequest!.statusDisplay,
                  style: TextStyle(
                    color: widget.visionRequest!.statusColor,
                    fontSize: 12,
                    fontFamily: 'GilroyMedium',
                  ),
                ),
              ),
              if (widget.visionRequest!.budget != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SvgPicture.asset(
                        'assets/icons/pov_coin.svg',
                        width: 16,
                        height: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${(widget.visionRequest!.budget!).toInt()}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontSize: 12,
                          fontFamily: 'GilroyMedium',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text(
                'Requested by: ',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontFamily: 'GilroyMedium',
                ),
              ),
              Text(
                widget.visionRequest!.requester.username,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontFamily: 'GilroyBold',
                ),
              ),
            ],
          ),
          if (widget.visionRequest!.deadline != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Text(
                  'Deadline: ',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontFamily: 'GilroyMedium',
                  ),
                ),
                Text(
                  '${widget.visionRequest!.deadline!.day}/${widget.visionRequest!.deadline!.month}/${widget.visionRequest!.deadline!.year}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontFamily: 'GilroyBold',
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHashtagSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Add some Hashtags',
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontFamily: AppFonts.gilroyMedium),
            ),
            Text(
              '${_hashtags.length}/5',
              style: TextStyle(
                color: _hashtags.length >= 5 
                    ? Theme.of(context).colorScheme.error 
                    : Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                fontSize: 14,
                fontFamily: AppFonts.gilroyMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        HashtagSection(
          onDelete: (int index) {
            setState(() {
              _hashtags.removeAt(index);
            });
          },
          onChange: (String newValue) {
            if (_hashtags.length >= 5) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Maximum 5 hashtags allowed')),
              );
              return;
            }
            
            if (!_hashtags.contains(newValue)) {
              setState(() {
                _hashtags.add(newValue);
              });
            }
          },
          profileProvider: Provider.of<ProfileProvider>(context, listen: false),
          initialHashtags: _hashtags,
        ),
      ],
    );
  }

  Widget _buildVideoPreview() {
    if (widget.thumbnailUrl != null) {
      return _buildPreviewContent(widget.thumbnailUrl!);
    } else {
      return FutureBuilder<String?> (
        future: _thumbnailFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            final thumbnailPath = snapshot.data ?? widget.videoPath!;
            return _buildPreviewContent(thumbnailPath);
          } else {
            return const Center(child: CircularProgressIndicator());
          }
        },
      );
    }
  }

  Widget _buildPreviewInteractiveStory() {
    return Container(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Interactive Story Preview:',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontFamily: AppFonts.gilroyMedium,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          if (widget.storyNodes != null && widget.storyNodes!.isNotEmpty)
            FutureBuilder<String?>(
              future: _generateThumbnailFromVideo(
                  widget.storyNodes![0].videoUrl),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.done) {
                  final thumbnailPath = snapshot.data;
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: double.infinity,
                        height: 200,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 10,
                              spreadRadius: 5,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: thumbnailPath != null
                              ? Image.file(
                                  File(thumbnailPath),
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                )
                              : Container(
                                  color: Colors.grey,
                                  child: const Center(
                                    child: Text('No thumbnail available'),
                                  ),
                                ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => WatchVisionScreen(
                                visions: [
                                  Vision(
                                    pk: -1,
                                    title: _titleController.text.isNotEmpty
                                        ? _titleController.text
                                        : 'Preview',
                                    thumbnail: _thumbnail?.path ?? '',
                                    description: _descriptionController.text,
                                    views: 0,
                                    url: widget.storyNodes![0].videoUrl!,
                                    creator: null,
                                    likes: 0,
                                    interests: _hashtags,
                                    live: false,
                                    aspectRatio: _selectedAspectRatio,
                                    stereoMapping: _selectedStereoMapping.toLowerCase().replaceAll(' ', ''),
                                    createdAt: DateTime.now(),
                                    isLocked: false,
                                    isLiked: false,
                                    status: 'preview',
                                    isInteractive: true,
                                    storyNodes: widget.storyNodes,
                                  )
                                ],
                                enableRecommendations: false,
                                enableChat: false,
                                isTesting: true,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.5),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.play_arrow,
                            color: Colors.white,
                            size: 40,
                          ),
                        ),
                      ),
                    ],
                  );
                } else {
                  return const Center(child: CircularProgressIndicator());
                }
              },
            )
          else
            Text(
              'No interactive story nodes available.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                fontFamily: AppFonts.gilroyRegular,
                fontStyle: FontStyle.italic,
              ),
            ),
        ],
      ),
    );
  }

  Future<String?> _generateThumbnailFromVideo(String? videoUrl) async {
    if (videoUrl == null) return null;

    try {
      final thumbnail = await VideoThumbnail.thumbnailFile(
        video: videoUrl,
        imageFormat: ImageFormat.JPEG,
        maxWidth: 512,
        quality: 75,
      );
      return thumbnail;
    } catch (e) {
      print('Error generating thumbnail: $e');
      return null;
    }
  }

  Widget _buildPreviewContent(String imagePath) {
    final width = int.tryParse(widget.width ?? '0') ?? 0;
    final height = int.tryParse(widget.height ?? '0') ?? 0;
    final isHighResolution = width > 3840 || height > 2160;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isHighResolution)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Theme.of(context).colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Your video is above 4K resolution. A 5-second preview is being generated for smooth playback. The original file will be used when uploading.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 14,
                      fontFamily: 'GilroyMedium',
                    ),
                  ),
                ),
              ],
            ),
          ),
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: double.infinity,
              height: 256,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 10,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: widget.thumbnailUrl != null &&
                            widget.thumbnailUrl!.startsWith('http')
                        ? Image.network(
                            imagePath,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                          )
                        : Image.file(
                            File(imagePath),
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                          ),
                  ),
                  if (!_isGeneratingPreview && !_previewGenerationFailed)
                    GestureDetector(
                      onTap: () {
                        Navigator.of(context)
                            .push(MaterialPageRoute(builder: (context) {
                          if (widget.storyNodes != null) {
                            return WatchVisionScreen(
                              visions: [
                                Vision(
                                  pk: -1,
                                  title: _titleController.text.isNotEmpty
                                      ? _titleController.text
                                      : 'Preview',
                                  thumbnail: _thumbnail?.path ?? '',
                                  description: _descriptionController.text,
                                  views: 0,
                                  url: _previewPath != null 
                                      ? 'file://$_previewPath'
                                      : widget.storyNodes![0].videoUrl!,
                                  creator: null,
                                  likes: 0,
                                  interests: _hashtags,
                                  live: false,
                                  aspectRatio: _selectedAspectRatio,
                                  stereoMapping: _selectedStereoMapping.toLowerCase().replaceAll(' ', ''),
                                  createdAt: DateTime.now(),
                                  isLocked: false,
                                  isLiked: false,
                                  status: 'preview',
                                  isInteractive: true,
                                  storyNodes: widget.storyNodes,
                                )
                              ],
                              enableRecommendations: false,
                              enableChat: false,
                              isTesting: true,
                            );
                          } else {
                            return WatchVisionScreen(
                              visions: [
                                Vision(
                                  pk: -1,
                                  title: _titleController.text.isNotEmpty
                                      ? _titleController.text
                                      : 'Preview',
                                  thumbnail: _thumbnail?.path ?? '',
                                  description: _descriptionController.text,
                                  views: 0,
                                  url: _previewPath != null
                                      ? 'file://$_previewPath'
                                      : (widget.videoPath!.startsWith('http')
                                          ? widget.videoPath!
                                          : 'file://${widget.videoPath!}'),
                                  creator: null,
                                  likes: 0,
                                  interests: _hashtags,
                                  live: false,
                                  aspectRatio: _selectedAspectRatio,
                                  stereoMapping: _selectedStereoMapping.toLowerCase().replaceAll(' ', ''),
                                  createdAt: DateTime.now(),
                                  isLocked: false,
                                  isLiked: false,
                                  status: 'preview',
                                  isInteractive: false,
                                  storyNodes: null,
                                )
                              ],
                              enableRecommendations: false,
                              enableChat: false,
                              // Only pass auth token for Google Drive videos when not using preview
                              authToken: _previewPath == null && widget.isGoogleDrive ? widget.authToken : null,
                            );
                          }
                        }));
                      },
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow,
                          color: Colors.white,
                          size: 48,
                        ),
                      ),
                    ),
                  if (_isGeneratingPreview)
                    Container(
                      width: double.infinity,
                      height: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 32,
                            height: 32,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Generating preview...',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontFamily: 'GilroyMedium',
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (_previewGenerationFailed)
                    Container(
                      width: double.infinity,
                      height: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Colors.red,
                            size: 48,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Preview generation failed',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontFamily: 'GilroyMedium',
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Original file too large to preview',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 14,
                              fontFamily: 'GilroyMedium',
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<String?> _generateThumbnail() async {
    if (_thumbnail != null) return _thumbnail!.path;
    if (widget.thumbnailPath != null) return widget.thumbnailPath;
    if (widget.videoPath == null) return null;

    try {
      String videoPath = widget.videoPath!;
      if (videoPath.startsWith('http')) {
        // For remote videos, use the URL directly
        videoPath = widget.videoPath!;
      } else if (!videoPath.startsWith('file://')) {
        // For local files, ensure proper file:// prefix
        videoPath = 'file://$videoPath';
      }

      final thumbnailPath = await VideoThumbnail.thumbnailFile(
        video: videoPath,
        imageFormat: ImageFormat.JPEG,
        maxHeight: 256,
        quality: 75,
      );

      if (thumbnailPath != null) {
        setState(() {
          _thumbnail = File(thumbnailPath);
        });
      }

      return thumbnailPath;
    } catch (e) {
      print('Error generating thumbnail: $e');
      return widget.videoPath;
    }
  }

  Widget _buildAspectRatioSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aspect Ratio',
          style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontFamily: AppFonts.gilroyMedium),
        ),
        const SizedBox(height: 8),
        Row(
          children: ['16:9', 'VR180', 'VR360']
              .map((ratio) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ElevatedButton(
                        onPressed: () =>
                            setState(() => _selectedAspectRatio = ratio),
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
      ],
    );
  }

  Widget _buildStereoMappingSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Stereo Mapping',
          style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontFamily: AppFonts.gilroyMedium),
        ),
        const SizedBox(height: 8),
        Row(
          children: ['Normal', 'Side By Side', 'Top Bottom']
              .map((mapping) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ElevatedButton(
                        onPressed: () =>
                            setState(() => _selectedStereoMapping = mapping),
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
    );
  }

  Widget _buildVideoStyleSelector() {
    final bool isHeightProvided = widget.height != null;
    final height = int.tryParse(widget.height ?? '0') ?? 0;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Resolution',
          style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontFamily: AppFonts.gilroyMedium),
        ),
        if (isHeightProvided) 
          const SizedBox(height: 8),
        if (isHeightProvided)
          Text(
            'Resolution automatically selected based on video height',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              fontSize: 14,
              fontFamily: AppFonts.gilroyMedium,
              fontStyle: FontStyle.italic,
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: ['1080p', '2160p', '4320p']
              .map((resolution) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ElevatedButton(
                        onPressed: isHeightProvided ? null : () => setState(() => _selectedResolution = resolution),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _selectedResolution == resolution
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(
                              color: _selectedResolution == resolution
                                  ? Colors.transparent
                                  : Colors.white,
                              width: 1,
                            ),
                          ),
                          minimumSize: const Size(0, 64),
                          disabledBackgroundColor: _selectedResolution == resolution
                              ? Theme.of(context).colorScheme.primary.withOpacity(0.7)
                              : Theme.of(context).colorScheme.surface.withOpacity(0.3),
                        ),
                        child: Center(
                          child: Text(
                            resolution,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: isHeightProvided && _selectedResolution != resolution
                                  ? Theme.of(context).colorScheme.onSurface.withOpacity(0.3)
                              : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ))
              .toList(),
        ),
      ],
    );
  }

  Widget _buildAccessTypeSelector() {
    bool isPayPerView = _selectedAccessType == 'pay-per-view';
    String baseAccessType = isPayPerView ? 'premium' : _selectedAccessType;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Access Type',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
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
                        onPressed: () => setState(() {
                          _selectedAccessType = type;
                          if (type == 'free') {
                            _priceController.clear();
                          }
                        }),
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
                          style: const TextStyle(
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
                _selectedAccessType = value == true ? 'pay-per-view' : 'premium';
                if (!value!) {
                  _priceController.clear();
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
                controller: _priceController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (value) {
                  setState(() {
                    double? price = double.tryParse(value);
                    if (price != null && price > 10000) {
                      _priceError = 'Maximum price is 10 000';
                    } else {
                      _priceError = null;
                    }
                  });
                },
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 20,
                  ),
                  border: InputBorder.none,
                  hintText: 'Enter price in credits',
                  errorText: _priceError,
                  helperText: 'Maximum price is 10 000',
                  helperStyle: const TextStyle(height: 3),
                  errorStyle: const TextStyle(height:  3),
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
      ],
    );
  }

  Future<void> _selectDateTime() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: _eventDateTime,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (pickedDate != null) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_eventDateTime),
      );

      if (pickedTime != null) {
        setState(() {
          _eventDateTime = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        });
      }
    }
  }

  Widget _buildDateTimePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'When does your event start?',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontFamily: AppFonts.gilroyMedium),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: _selectDateTime,
          child: Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_eventDateTime.day}/${_eventDateTime.month}/${_eventDateTime.year} at ${_eventDateTime.hour}:${_eventDateTime.minute.toString().padLeft(2, '0')}',
                  style:
                      TextStyle(color: Theme.of(context).colorScheme.onSurface),
                ),
                Icon(Icons.calendar_today,
                    color: Theme.of(context).colorScheme.onSurface),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
