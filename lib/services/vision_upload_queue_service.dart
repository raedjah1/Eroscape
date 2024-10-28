import 'dart:async';
import 'dart:io';
import 'dart:collection';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:pov/screens/spectator_screens/interactive_story_page.dart';
import 'package:pov/services/api/vision_service.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

enum UploadTaskStatus {
  queued,
  uploading,
  publishing,
  completed,
  failed,
  cancelled
}

class VisionUploadTask {
  final String id;
  final File? videoFile;
  File? thumbnailFile;
  final String title;
  final String description;
  final List<String> hashtags;
  final bool isLive;
  final List<String>? interests;
  final Map<String, dynamic>? googleDriveFileInfo;
  final bool isHighlight;
  UploadTaskStatus status;
  double progress;
  int retryCount;
  
  // Fields for interactive story
  final List<StoryNode>? storyNodes;

  VisionUploadTask({
    required this.id,
    this.videoFile,
    this.thumbnailFile,
    required this.title,
    required this.description,
    required this.hashtags,
    this.isLive = false,
    this.interests,
    this.googleDriveFileInfo,
    this.isHighlight = false,
    this.status = UploadTaskStatus.queued,
    this.progress = 0.0,
    this.retryCount = 0,
    this.storyNodes,
  });
}

class VisionUploadQueueService extends ChangeNotifier {
  final VisionService _visionService;
  final Queue<VisionUploadTask> _uploadQueue = Queue<VisionUploadTask>();
  final List<VisionUploadTask> _completedTasks = [];

  bool _isUploading = false;

  VisionUploadQueueService(this._visionService);

  List<VisionUploadTask> get uploadQueue => List.unmodifiable(_uploadQueue);
  List<VisionUploadTask> get completedTasks =>
      List.unmodifiable(_completedTasks);

  Future<void> addToQueue(VisionUploadTask task) async {
    _uploadQueue.add(task);
    notifyListeners();
    if (!_isUploading) {
      _processQueue();
    }
  }

  Future<void> cancelUpload(String taskId) async {
    VisionUploadTask? task;

    try {
      task = _uploadQueue.firstWhere((t) => t.id == taskId);
    } catch (e) {
      print('Error finding task: $e');
      return;
    }

    if (_uploadQueue.first == task && _isUploading) {
      task.status = UploadTaskStatus.cancelled;
      _isUploading = false;
      _uploadQueue.removeFirst();
      notifyListeners();
      _processQueue();
    } else {
      _uploadQueue.remove(task);
      notifyListeners();
    }
  }

  Future<void> retryUpload(String taskId) async {
    VisionUploadTask? task;

    try {
      task = _uploadQueue.firstWhere((t) => t.id == taskId);
    } catch (e) {
      print('Error finding task: $e');
      return;
    }

    if ((task.status == UploadTaskStatus.failed ||
        task.status == UploadTaskStatus.cancelled)) {
      task.status = UploadTaskStatus.queued;
      task.progress = 0.0;
      task.retryCount = 0;
      _uploadQueue.remove(task);
      _completedTasks.remove(task);
      _uploadQueue.add(task);
      notifyListeners();

      if (!_isUploading) {
        _processQueue();
      }
    }
  }

  Future<void> _processQueue() async {
    if (_uploadQueue.isEmpty) {
      _isUploading = false;
      return;
    }

    _isUploading = true;
    final task = _uploadQueue.first;
    task.status = UploadTaskStatus.uploading;
    notifyListeners();

    // try {
      Map<String, dynamic> result;
      if (task.videoFile != null) {
        result = await _uploadLiveVision(task);
      } else if (task.storyNodes != null) {
        result = await _uploadInteractiveStory(task);
      } else {
        result = await _uploadGoogleDriveVision(task);
      }

      if (result['error'] == true) {
        print('Error: ${result['message']}');
      }

      task.status = UploadTaskStatus.completed;
      _completedTasks.add(task);
      _uploadQueue.removeFirst();
      notifyListeners();

    _processQueue();
  }

  Future<void> _handleUploadError(VisionUploadTask task, dynamic error) async {
    task.status = UploadTaskStatus.failed;
    if (task.retryCount < 3) {
      task.retryCount++;
      final delay = Duration(seconds: pow(2, task.retryCount).toInt());
      await Future.delayed(delay);
      task.status = UploadTaskStatus.queued;
      task.progress = 0.0;

      // If it's the only task in the queue, start the upload process
      if (_uploadQueue.length == 1) {
        _processQueue();
      }
    } else {
      _completedTasks.add(task);
      _uploadQueue.removeFirst();
    }

    notifyListeners();
  }

  Future<File> _generateThumbnail(File videoFile) async {
    final thumbnailPath = await VideoThumbnail.thumbnailFile(
      video: videoFile.path,
      imageFormat: ImageFormat.JPEG,
      maxHeight: 256,
      quality: 75,
    );

    if (thumbnailPath != null) {
      return File(thumbnailPath);
    } else {
      throw Exception('Failed to generate thumbnail');
    }
  }

  Future<Map<String, dynamic>> _uploadLiveVision(VisionUploadTask task) async {
    // Check if thumbnail exists, if not, generate it
    if (task.thumbnailFile == null) {
      print('Thumbnail does not exist. Generating thumbnail...');

      try {
        final thumbnailFile = await _generateThumbnail(task.videoFile!);
        task.thumbnailFile = thumbnailFile;
        print('Thumbnail generated successfully.');
      } catch (e) {
        print('Error generating thumbnail: $e');
        // If thumbnail generation fails, we'll proceed with the upload without it
      }
    }

    Map<String, dynamic> result = await _visionService.uploadVision(
      task.videoFile!.path,
      task.thumbnailFile!.path,
      task.title,
      task.description,
      task.hashtags,
      task.isHighlight,
      (progress) => _updateProgress(task, progress),
      (error) => _handleUploadError(task, error),
    );

    return result;
  }


  Future<Map<String, dynamic>> _uploadGoogleDriveVision(
      VisionUploadTask task) async {
    if (task.googleDriveFileInfo != null) {
      return await _visionService.uploadVisionFromGoogleDrive(
        task.title,
        task.description,
        task.hashtags,
        task.thumbnailFile?.path ?? '',
        task.googleDriveFileInfo!,
        task.isHighlight,
        (progress) => _updateProgress(task, progress)
      );
    }

    return {'error': true, 'message': 'No Google Drive file info provided'};
  }

  Future<Map<String, dynamic>> _uploadInteractiveStory(VisionUploadTask task) async {
    if (task.storyNodes != null) {
      double overallProgress = 0.0;
      int totalNodes = task.storyNodes!.length;
      List<StoryNode> uploadedNodes = [];

      for (int i = 0; i < totalNodes; i++) {
        await _uploadLiveVision(task);

        uploadedNodes.add(task.storyNodes![i]);
        overallProgress += 1.0 / totalNodes;
        
        _updateProgress(task, overallProgress);
      }

      // After all nodes are uploaded, create the interactive story
      return await _visionService.createInteractiveStory(
        task.title,
        task.description,
        task.hashtags,
        uploadedNodes,
      );
    }

    return {'error': true, 'message': 'No story nodes provided'};
  }

  void _updateProgress(VisionUploadTask task, double progress) {
    print('Updating progress: $progress');
    print('Task progress: ${task.progress}');
    print('Task status: ${task.status}');
    print('Task videoFile: ${task.videoFile}');
    print('Task thumbnailFile: ${task.thumbnailFile}');
    print('Task title: ${task.title}');
    print('Task description: ${task.description}');
    print('Task hashtags: ${task.hashtags}');
    print('Task isHighlight: ${task.isHighlight}');
    print('Task googleDriveFileInfo: ${task.googleDriveFileInfo}');
    print('Task storyNodes: ${task.storyNodes}');
    print('Task id: ${task.id}');
    
    task.progress = progress;
    notifyListeners();
  }

  @override
  void dispose() {
    super.dispose();
  }
}
