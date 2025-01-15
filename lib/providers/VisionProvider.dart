import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/services/api/vision_service.dart';
import 'package:pov/models/comment.dart';
import 'package:pov/models/poll.dart';
import 'package:pov/services/firestore_service.dart';
import 'package:pov/services/vision_upload_queue_service.dart';

class VisionProvider with ChangeNotifier {
  final VisionService _visionService;
  final FirestoreService _firestoreService = FirestoreService();
  late final VisionUploadQueueService _uploadQueueService;

  VisionProvider(this._visionService) {
    _uploadQueueService = VisionUploadQueueService(_visionService);
  }

  final Map<int, List<Vision>> _recommendedVisions = {};
  final Map<int, List<Vision>> _trendingVisions = {};
  final Map<int, List<Vision>> _subscriptionVisions = {};
  final Map<int, Map<int, List<Vision>>> _creatorVisions = {};
  final Map<String, Map<int, List<Vision>>> _interestVisions = {};
  final Map<int, Map<int, List<Comment>>> _visionComments = {};
  final Map<int, Poll> _polls = {};
  List<Vision> _encodingVisions = [];

  bool _isLoading = false;
  String? _errorMessage;
  bool _hasError = false;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasError => _hasError;
  List<Vision> get encodingVisions => List.unmodifiable(_encodingVisions);

  void _setLoading(bool value) {
    _isLoading = value;
  }

  void _setError(String? message) {
    _errorMessage = message;
    _hasError = message != null;
  }

  Future<List<Vision>> getEncodingVisions() async {
    try {
      List<Vision> _encodingVisionsList = await _visionService.getEncodingVisions();
      notifyListeners();
      print('Encoding visions fetched: ${_encodingVisionsList}');

      return _encodingVisionsList;
    } catch (e) {
      print('Error fetching encoding visions: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> uploadVision(
      String videoPath,
      String thumbnailPath,
      String title,
      String description,
      List<String> hashtags,
      Function(double) onProgress,
      Function(String) onError,
      [bool isHighlight = false]) async {
    _setLoading(true);
    final result = await _visionService.uploadVision(
        videoPath, thumbnailPath, title, description, hashtags, isHighlight, onProgress, onError);
    _setLoading(false);
    return result;
  }

  Future<Map<String, dynamic>> createLiveVision(String title,
      String description, List<String> interests, String thumbnailPath) async {
    _setLoading(true);
    final result = await _visionService.createLiveVision(
        title, description, interests, thumbnailPath);
    _setLoading(false);
    return result;
  }

  Future<Map<String, dynamic>> uploadThumbnail(
      String thumbnailPath, int visionPk) async {
    _setLoading(true);
    final result =
        await _visionService.uploadThumbnail(thumbnailPath, visionPk);
    _setLoading(false);
    return result;
  }

  Future<Map<String, dynamic>> getVisionInfo(int visionPk) async {
    _setLoading(true);
    final result = await _visionService.getVisionInfo(visionPk);
    _setLoading(false);
    return result;
  }

  Future<List<Vision>> getRecommendedVisions({int page = 1}) async {
    _setLoading(true);
    final result = await _visionService.getRecommendedVisions(page: page);
    if (!result.containsKey('error')) {
      _recommendedVisions[page] =
          (result['results'] as List).map((v) => Vision.fromJson(v)).toList();
    }
    _setLoading(false);
    return _recommendedVisions[page] ?? [];
  }

  Future<List<Vision>> getVisionsByCreator(int creatorId,
      {int page = 1, String interest = ''}) async {
    _setLoading(true);
    final result =
        await _visionService.getVisionsByCreator(creatorId, page: page, interest: interest);
    if (!result.containsKey('error')) {
      _creatorVisions[creatorId] ??= {};
      _creatorVisions[creatorId]![page] =
          (result['results'] as List).map((v) => Vision.fromJson(v)).toList();
    }
    _setLoading(false);
    return _creatorVisions[creatorId]?[page] ?? [];
  }

  Future<List<Vision>> getVisionsByInterest(List<String> interests,
      {int page = 1}) async {
    String interestKey = interests.join(',');
    _setLoading(true);
    final result =
        await _visionService.getVisionsByInterest(interests, page: page);
    if (!result.containsKey('error')) {
      _interestVisions[interestKey] ??= {};
      _interestVisions[interestKey]![page] =
          (result['results'] as List).map((v) => Vision.fromJson(v)).toList();
    }
    _setLoading(false);
    return _interestVisions[interestKey]?[page] ?? [];
  }

  Future<Map<String, dynamic>> likeOrDislikeVision(int visionPk) async {
    try {
      final result = await _visionService.likeOrDislikeVision(visionPk);
      
      if (result['success']) {
        // Update vision in all lists
        _updateVisionInLists(visionPk, (vision) {
          return Vision(
            pk: vision.pk,
            title: vision.title,
            thumbnail: vision.thumbnail,
            creator: vision.creator,
            views: vision.views,
            url: vision.url,
            likes: result['likes'],
            live: vision.live,
            aspectRatio: vision.aspectRatio,
            stereoMapping: vision.stereoMapping,
            description: vision.description,
            status: vision.status,
            isLocked: vision.isLocked,
            isLiked: result['message'] == 'Vision liked',
            createdAt: vision.createdAt,
            isInteractive: vision.isInteractive,
            storyNodes: vision.storyNodes,
          );
        });
      }
      
      return result;
    } catch (e) {
      print('Error in likeOrDislikeVision: $e');
      return {
        'success': false,
        'message': 'Failed to update like status',
        'likes': null,
      };
    }
  }

  Future<List<Vision>> getSubscriptionVisions({int page = 1}) async {
    _setLoading(true);
    final result = await _visionService.getSubscriptionVisions(page: page);
    if (!result.containsKey('error')) {
      _subscriptionVisions[page] =
          (result['results'] as List).map((v) => Vision.fromJson(v)).toList();
    }
    _setLoading(false);
    return _subscriptionVisions[page] ?? [];
  }

  Future<List<Vision>> getTrendingVisions({int page = 1}) async {
    _setLoading(true);
    final result = await _visionService.getTrendingVisions(page: page);
    if (!result.containsKey('error')) {
      _trendingVisions[page] =
          (result['results'] as List).map((v) => Vision.fromJson(v)).toList();
    }
    _setLoading(false);
    return _trendingVisions[page] ?? [];
  }

  Future<bool> endLiveVision(int visionPk) async {
    _setLoading(true);
    final result = await _visionService.endLiveVision(visionPk);
    if (result) {
      _updateVisionInLists(visionPk, (vision) {
        return Vision(
          pk: vision.pk,
          title: vision.title,
          thumbnail: vision.thumbnail,
          creator: vision.creator,
          views: vision.views,
          url: vision.url,
          likes: vision.likes,
          live: false,
          aspectRatio: vision.aspectRatio,
          stereoMapping: vision.stereoMapping,
          description: vision.description,
          status: vision.status,
          isLocked: vision.isLocked,
          isLiked: vision.isLiked,
          createdAt: vision.createdAt,
          isInteractive: vision.isInteractive,
          storyNodes: vision.storyNodes,
        );
      });
    }
    _setLoading(false);
    return result;
  }

  Future<bool> likeComment(int commentPk) async {
    final result = await _visionService.likeComment(commentPk);
    if (result) {
      _updateCommentInLists(commentPk, (comment) {
        comment.likesCount += 1;
        return comment;
      });
    }
    return result;
  }

  Future<bool> unlikeComment(int commentPk) async {
    final result = await _visionService.unlikeComment(commentPk);
    if (result) {
      _updateCommentInLists(commentPk, (comment) {
        comment.likesCount =
            comment.likesCount > 0 ? comment.likesCount - 1 : 0;
        return comment;
      });
    }
    return result;
  }

  Future<List<Vision>> searchVisions(String query,
      {String? interest, int page = 1}) async {
    _setLoading(true);
    final result = await _visionService.searchVisions(query,
        interest: interest, page: page);
    _setLoading(false);
    if (!result.containsKey('error')) {
      return (result['results'] as List)
          .map((v) => Vision.fromJson(v))
          .toList();
    }
    return [];
  }

  Future<List<Comment>> getVisionComments(int visionId, {int page = 1}) async {
    _setLoading(true);
    final result = await _visionService.getVisionComments(visionId, page: page);
    if (!result.containsKey('error')) {
      _visionComments[visionId] ??= {};
      _visionComments[visionId]![page] =
          (result['results'] as List).map((c) => Comment.fromJson(c)).toList();
    }
    _setLoading(false);
    return _visionComments[visionId]?[page] ?? [];
  }

  Future<List<Comment>> getCommentReplies(int commentId, {int page = 1}) async {
    _setLoading(true);
    final result =
        await _visionService.getCommentReplies(commentId, page: page);
    _setLoading(false);
    if (!result.containsKey('error')) {
      return (result['results'] as List)
          .map((c) => Comment.fromJson(c))
          .toList();
    }
    return [];
  }

  Future<Poll?> createPoll(
      int visionId, String question, List<String> options) async {
    _setLoading(true);
    final poll = await _visionService.createPoll(visionId, question, options);
    if (poll != null) {
      _polls[poll.pk] = poll;
    }
    _setLoading(false);
    return poll;
  }

  Future<Poll?> getPollDetails(int pollId) async {
    if (!_polls.containsKey(pollId)) {
      _setLoading(true);
      final poll = await _visionService.getPollDetails(pollId);
      if (poll != null) {
        _polls[pollId] = poll;
      }
      _setLoading(false);
    }
    return _polls[pollId];
  }

  Future<bool> submitPollVote(int pollItemId) async {
    _setLoading(true);
    final result = await _visionService.submitPollVote(pollItemId);
    _setLoading(false);
    return result;
  }

  void _updateVisionInLists(
      int visionPk, Vision Function(Vision) updateFunction) {
    void updateInMap(Map<int, List<Vision>> map) {
      map.forEach((key, list) {
        final index = list.indexWhere((v) => v.pk == visionPk);
        if (index != -1) {
          list[index] = updateFunction(list[index]);
        }
      });
    }

    updateInMap(_recommendedVisions);
    updateInMap(_trendingVisions);
    updateInMap(_subscriptionVisions);
    _creatorVisions.values.forEach(updateInMap);
    _interestVisions.values.forEach(updateInMap);

    notifyListeners();
  }

  void _updateCommentInLists(
      int commentPk, Comment Function(Comment) updateFunction) {
    _visionComments.forEach((visionId, pageMap) {
      pageMap.forEach((page, comments) {
        final index = comments.indexWhere((c) => c.pk == commentPk);
        if (index != -1) {
          comments[index] = updateFunction(comments[index]);
        }
      });
    });

    notifyListeners();
  }

  Stream<Poll> getPollStream(int pollId) {
    return _firestoreService.getPollStream(pollId);
  }

  Future<void> refreshAllData() async {
    _setLoading(true);

    await Future.wait([
      getRecommendedVisions(page: 1),
      getTrendingVisions(page: 1),
      getSubscriptionVisions(page: 1),
    ]);

    _setLoading(false);
  }

  Future<void> queueVisionUpload({
    File? videoFile,
    File? thumbnailFile,
    required String title,
    required String description,
    required List<String> hashtags,
    Map<String, dynamic>? googleDriveFileInfo,
    bool isHighlight = false,
  }) async {
    final task = VisionUploadTask(
      videoFile: videoFile,
      thumbnailFile: thumbnailFile,
      title: title,
      description: description,
      hashtags: hashtags,
      googleDriveFileInfo: googleDriveFileInfo,
      isHighlight: isHighlight, id: '',
    );
    await _uploadQueueService.addToQueue(task);
    notifyListeners();
  }

  // Add this new method to queue a live vision creation (handles both local and Google Drive files)
  // Future<void> queueLiveVisionCreation({
  //   File? videoFile,
  //   File? thumbnailFile,
  //   required String title,
  //   required String description,
  //   required List<String> interests,
  //   Map<String, dynamic>? googleDriveFileInfo,
  // }) async {
  //   final task = VisionUploadTask(
  //     videoFile: videoFile,
  //     thumbnailFile: thumbnailFile,
  //     title: title,
  //     description: description,
  //     hashtags: [], // Live visions don't use hashtags in this context
  //     isLive: true,
  //     interests: interests,
  //     googleDriveFileInfo: googleDriveFileInfo, id: '',
  //   );
  //   await _uploadQueueService.addToQueue(task);
  //   notifyListeners();
  // }

  // // Add this method to get the upload progress stream
  // Stream<VisionUploadTask> get uploadProgressStream => _uploadQueueService.progressStream;

  // // Add this method to cancel an upload task
  // Future<void> cancelUpload(VisionUploadTask task) async {
  //   await _uploadQueueService.cancelUpload(task);
  //   notifyListeners();
  // }

  // // Add this method to retry a failed upload
  // Future<void> retryUpload(VisionUploadTask task) async {
  //   await _uploadQueueService.retryUpload(task);
  //   notifyListeners();
  // }

  Future<List<Vision>> getFilteredVisions({
    required int creatorId,
    DateTime? startDate,
    DateTime? endDate,
    bool draftsOnly = false,
    String sortBy = 'Newest',
    String? searchQuery,
    List<String> hashtags = const [],
    int page = 1,
  }) async {
    _setLoading(true);
    _setError(null); // Clear any previous errors
    
    try {
      final result = await _visionService.getFilteredVisions(
        creatorId: creatorId,
        startDate: startDate,
        endDate: endDate,
        draftsOnly: draftsOnly,
        sortBy: sortBy,
        searchQuery: searchQuery,
        hashtags: hashtags,
        page: page,
      );
      
      if (result.containsKey('error')) {
        _setError(result['message'] ?? 'An error occurred while fetching visions');
        return [];
      }

      if (page == 1) {
        _creatorVisions[creatorId] = {};
      }
      _creatorVisions[creatorId]![page] =
          (result['results'] as List).map((v) => Vision.fromJson(v)).toList();
      
      return _creatorVisions[creatorId]?[page] ?? [];
    } catch (e) {
      _setError('Failed to fetch visions: ${e.toString()}');
      return [];
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> addView(int visionPk) async {
    try {
      final result = await _visionService.addView(visionPk);
      
      if (!result.containsKey('error')) {
        // Update the view count in all relevant vision lists
        _updateVisionInLists(visionPk, (vision) {
          return Vision(
            pk: vision.pk,
            title: vision.title,
            thumbnail: vision.thumbnail,
            creator: vision.creator,
            views: result['views'],
            url: vision.url,
            likes: vision.likes,
            live: vision.live,
            aspectRatio: vision.aspectRatio,
            stereoMapping: vision.stereoMapping,
            description: vision.description,
            status: vision.status,
            isLocked: vision.isLocked,
            isLiked: vision.isLiked,
            createdAt: vision.createdAt,
            isInteractive: vision.isInteractive,
            storyNodes: vision.storyNodes,
          );
        });
        return true;
      }
      return false;
    } catch (error) {
      _setError('Failed to update view count: $error');
      return false;
    }
  }
}
