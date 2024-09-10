import 'dart:async';
import 'dart:io';
import 'dart:collection';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:pov/screens/spectator_screens/interactive_story_page.dart';
import 'package:pov/services/api/vision_service.dart';
import 'package:live_file_publisher/live_file_publisher.dart';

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
  final File? thumbnailFile;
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
  final _liveFilePublisher = LiveFilePublisher();

  VisionUploadQueueService(this._visionService) {
    _liveFilePublisher.addStateListener(_onPublishingStateChanged);
    _liveFilePublisher.addErrorListener(_onPublishingError);
  }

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

    try {
      Map<String, dynamic> result;
      if (task.isLive) {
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
    } catch (e) {
      print('Upload failed: $e');
      await _handleUploadError(task, e);
    }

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
    } else {
      _completedTasks.add(task);
      _uploadQueue.removeFirst();
    }
    notifyListeners();
  }

  Future<Map<String, dynamic>> _uploadLiveVision(VisionUploadTask task) async {
    final result = await _visionService.createLiveVision(
      task.title,
      task.description,
      task.interests!,
      task.thumbnailFile?.path ?? '',
    );

    if (result['error'] != true) {
      await _publishLiveVision(
          task, result['rtmp_stream_link'], result['rtmp_stream_key']);
    }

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
        (progress) => _updateProgress(task, progress),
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

  Future<void> _publishLiveVision(
      VisionUploadTask task, String rtmpUrl, String streamKey) async {
    task.status = UploadTaskStatus.publishing;
    notifyListeners();

    if (task.videoFile != null) {
      _liveFilePublisher.connect(url: rtmpUrl, mode: PublisherProtocol.RTMP);
      _liveFilePublisher.publish(
        startTime: '00:00:00',
        filePath: task.videoFile!.path,
        name: streamKey,
      );
    } else if (task.googleDriveFileInfo != null) {
      // Assume backend handles publishing for Google Drive files
      task.status = UploadTaskStatus.completed;
      notifyListeners();
    }
  }

  void _updateProgress(VisionUploadTask task, double progress) {
    task.progress = progress;
    notifyListeners();
  }

  void _onPublishingStateChanged(PublishingState state) {
    VisionUploadTask? currentTask;

    try {
      currentTask = _uploadQueue.firstWhere(
        (task) => task.isLive && task.status == UploadTaskStatus.publishing,
      );
    } catch (e) {
      print('Error finding current live publishing task: $e');
      return;
    }

    if (state == PublishingState.Publishing) {
      currentTask.progress = 1.0;
    } else if (state == PublishingState.Normal) {
      currentTask.status = UploadTaskStatus.completed;
    }
    notifyListeners();
  }

  void _onPublishingError(Object error) {
    VisionUploadTask? currentTask;

    try {
      currentTask = _uploadQueue.firstWhere(
        (task) => task.isLive && task.status == UploadTaskStatus.publishing,
      );
    } catch (e) {
      print('Error finding current live publishing task: $e');
      return;
    }

    currentTask.status = UploadTaskStatus.failed;
    notifyListeners();
  }

  @override
  void dispose() {
    _liveFilePublisher.dispose();
    super.dispose();
  }
}
