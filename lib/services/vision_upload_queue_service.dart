import 'dart:async';
import 'dart:io';
import 'dart:collection';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:pov/screens/spectator_screens/interactive_story_page.dart';
import 'package:pov/services/api/vision_service.dart';
import 'package:pov/models/vision_request.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:pov/models/story_node.dart';
import 'package:pov/models/story_option.dart';

enum UploadTaskStatus {
  queued,
  uploading,
  publishing,
  encoding,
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
  final bool isHighlight;
  final String aspectRatio;
  final String stereoMapping;
  final String maxResolution;
  final String accessType;
  final double? priceCredits;
  UploadTaskStatus status;
  double progress;
  int retryCount;
  String? visionId;
  final VisionRequest? visionRequest;
  final String? googleDriveUrl;
  final String? googleDriveAuthToken;
  
  // Fields for interactive story
  List<StoryNode>? storyNodes;

  VisionUploadTask({
    required this.id,
    this.videoFile,
    this.thumbnailFile,
    required this.title,
    required this.description,
    required this.hashtags,
    this.isLive = false,
    this.interests,
    this.isHighlight = false,
    this.aspectRatio = '16:9',
    this.stereoMapping = 'Normal',
    this.maxResolution = '2160p',
    this.accessType = 'free',
    this.priceCredits,
    this.status = UploadTaskStatus.queued,
    this.progress = 0.0,
    this.retryCount = 0,
    this.storyNodes,
    this.visionId,
    this.visionRequest,
    this.googleDriveUrl,
    this.googleDriveAuthToken,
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

    Map<String, dynamic> result;
    if (task.videoFile != null && task.storyNodes == null) {
      result = await _uploadLiveVision(task);
    } else if (task.storyNodes != null) {
      result = await _uploadInteractiveStory(task);
    } else {
      result = await _uploadGoogleDriveVision(task);
    }

    if (result['error'] == true) {
      print('Error: ${result['message']}');
    }

    task.status = UploadTaskStatus.encoding;
    _completedTasks.add(task);
    
    if (_uploadQueue.isNotEmpty) {
      _uploadQueue.removeFirst();
    }
    
    notifyListeners();

    _processQueue();
  }

  Future<void> _handleUploadError(VisionUploadTask task, dynamic error) async {
    task.status = UploadTaskStatus.failed;
    task.progress = 0.0;

    _completedTasks.add(task);
    _uploadQueue.removeFirst();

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
    if (task.videoFile == null) {
      return {'error': true, 'message': 'No video file provided'};
    }

    // Check if thumbnail exists, if not, generate it
    if (task.thumbnailFile == null) {
      print('Thumbnail does not exist. Generating thumbnail...');

      try {
        final thumbnailFile = await _generateThumbnail(task.videoFile!);
        task.thumbnailFile = thumbnailFile;
        print('Thumbnail generated successfully.');
      } catch (e) {
        print('Error generating thumbnail: $e');
        return {'error': true, 'message': 'Failed to generate thumbnail: $e'};
      }
    }

    try {
      print('Uploading task with stereomapping: ${task.stereoMapping}');
      Map<String, dynamic> result = await _visionService.uploadVision(
        task.videoFile!.path,
        task.thumbnailFile!.path,
        task.title,
        task.description,
        task.hashtags,
        task.isHighlight,
        (progress) => _updateProgress(task, progress),
        (error) => _handleUploadError(task, error),
        aspectRatio: task.aspectRatio ?? '16:9',
        stereoMapping: task.stereoMapping ?? 'Normal',
        isInteractive: task.storyNodes != null && task.storyNodes!.isNotEmpty,
        visionRequest: task.visionRequest,
        accessType: task.accessType,
        priceCredits: task.priceCredits,
      );
      return result;
    } catch (e) {
      print('Error uploading vision: $e');
      return {'error': true, 'message': 'Failed to upload vision: $e'};
    }
  }

  Future<Map<String, dynamic>> _uploadGoogleDriveVision(
      VisionUploadTask task) async {
    if (task.googleDriveUrl != null && task.googleDriveAuthToken != null) {
      return await _visionService.uploadVisionFromGoogleDrive(
        task.title,
        task.description,
        task.hashtags,
        task.thumbnailFile?.path ?? '',
        task.googleDriveUrl!,
        task.googleDriveAuthToken!,
        task.isHighlight,
        (progress) => _updateProgress(task, progress),
        (error) => _handleUploadError(task, error),
        aspectRatio: task.aspectRatio,
        stereoMapping: task.stereoMapping,
        maxResolution: task.maxResolution,
        accessType: task.accessType,
        priceCredits: task.priceCredits,
        visionRequest: task.visionRequest,
      );
    }

    return {'error': true, 'message': 'No Google Drive URL or auth token provided'};
  }
  
  Future<Map<String, dynamic>> _uploadInteractiveStory(VisionUploadTask task) async {
    if (task.storyNodes == null || task.storyNodes!.isEmpty) {
      return {'error': true, 'message': 'No story nodes provided'};
    }

    double overallProgress = 0.0;
    int totalNodes = task.storyNodes!.length;
    List<StoryNode> uploadedNodes = [];

    // First create the interactive story (with thumbnail) to get the vision_id
    try {
      Map<String, dynamic> mainVisionResult = await _visionService.createInteractiveStory(
        task.title,
        task.description,
        task.hashtags,
        task.storyNodes!,
        accessType: task.accessType,
        priceCredits: task.priceCredits,
        visionRequest: task.visionRequest,
        thumbnail: task.thumbnailFile?.path,
        aspectRatio: task.aspectRatio,
        stereoMapping: task.stereoMapping,
      );

      if (mainVisionResult['error'] == true) {
        return mainVisionResult;
      }

      task.visionId = mainVisionResult['id'].toString();
      
      // Update story nodes with data from backend response if provided
      if (mainVisionResult['story_nodes'] != null) {
        List<dynamic> nodesData = mainVisionResult['story_nodes'];
        task.storyNodes = nodesData.map((nodeData) => StoryNode.fromJson(nodeData)).toList();
      }

      _updateProgress(task, 0.2); // 20% for main vision creation
    } catch (e) {
      print('Error creating interactive story: $e');
      return {'error': true, 'message': 'Failed to create interactive story: $e'};
    }

    print('My Story nodes: ${task.storyNodes?.map((node) => node.toJson())}');

    // Then upload each node
    for (int i = 0; i < totalNodes; i++) {
      StoryNode currentNode = task.storyNodes![i];

      print('Current node: ${currentNode.toJson()}');

      if (currentNode.isLocalVideo == true) {
        Map<String, dynamic> nodeResult = await _visionService.uploadInteractiveVisionNode(
            currentNode,
            task.visionId!,
            task.visionRequest,
            (progress) {
              double nodeProgress = 0.2 + ((i + progress) / totalNodes) * 0.8;
              _updateProgress(task, nodeProgress);
            },
            (error) => _handleUploadError(task, error),
          );

          if (nodeResult['error'] == true) {
            return nodeResult; // Return error if any option upload fails
          }
      }
      
      uploadedNodes.add(currentNode);
      overallProgress = 0.2 + ((i + 1.0) / totalNodes) * 0.8;
      _updateProgress(task, overallProgress);
    }

    return {'success': true, 'id': task.visionId};
  }

  void _updateProgress(VisionUploadTask task, double progress) {
    // print('Updating progress: $progress');
    // print('Task progress: ${task.progress}');
    // print('Task status: ${task.status}');
    // print('Task videoFile: ${task.videoFile}');
    // print('Task thumbnailFile: ${task.thumbnailFile}');
    // print('Task title: ${task.title}');
    // print('Task description: ${task.description}');
    // print('Task hashtags: ${task.hashtags}');
    // print('Task isHighlight: ${task.isHighlight}');
    // print('Task storyNodes: ${task.storyNodes?.map((node) => 'StoryNode(id: ${node.id}, title: ${node.question}, options: ${node.options.map((opt) => 'Option(text: ${opt.text}, videoUrl: ${opt.videoUrl}, nextNodeId: ${opt.nextNodeId}, pk: ${opt.pk})')})')}');
    // print('Task id: ${task.id}');
    
    task.progress = progress;
    notifyListeners();
  }

}
