import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:pov/models/draft_vision.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/services/api/vision_service.dart';
import 'package:pov/models/comment.dart';
import 'package:pov/models/poll.dart';
import 'package:pov/models/vision_request.dart';
import 'package:pov/services/firestore_service.dart';
import 'package:pov/services/vision_upload_queue_service.dart';

class VisionProvider with ChangeNotifier {
  final VisionService _visionService;
  final FirestoreService _firestoreService = FirestoreService();
  late final VisionUploadQueueService _uploadQueueService;

  // Add these class-level fields for error tracking
  int _consecutiveFailures = 0;
  DateTime? _lastErrorTime;
  Map<String, dynamic>? _banDetails;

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
  List<DraftVision> _draftVisions = [];
  final Map<int, List<Vision>> _ppvVisions = {};
  final Map<int, List<Vision>> _creatorTopPOVs = {};

  bool _isLoading = false;
  String? _errorMessage;
  bool _hasError = false;
  bool _isBanned = false;

  Vision? _latestLiveVision;
  Vision? get latestLiveVision => _latestLiveVision;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasError => _hasError;
  bool get isBanned => _isBanned;
  Map<String, dynamic>? get banDetails => _banDetails;
  List<Vision> get encodingVisions => List.unmodifiable(_encodingVisions);
  List<DraftVision> get draftVisions => List.unmodifiable(_draftVisions);

  List<Vision> getPPVVisionsByPage(int page) => _ppvVisions[page] ?? [];

  List<Vision> getCreatorVisions(int creatorId) {
    final creatorVisionMap = _creatorVisions[creatorId] ?? {};
    return creatorVisionMap.values.expand((list) => list).toList();
  }

  void cancelCreatorVisionsRequests() {
    print('VisionProvider: Cancelling any active creator vision requests');
    _visionService.cancelCreatorVisionsRequests();
  }

  void cancelSearchRequests() {
    _visionService.cancelSearchRequests();
  }

  bool isCancelledError() {
    return _errorMessage != null && _errorMessage!.toLowerCase().contains('cancel');
  }

  void clearCreatorVisions(int creatorId) {
    if (_creatorVisions.containsKey(creatorId)) {
      _creatorVisions[creatorId]?.clear();
      notifyListeners();
    }
  }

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
      [bool isHighlight = false,
      VisionRequest? visionRequest]) async {
    _setLoading(true);
    final result = await _visionService.uploadVision(
        videoPath, 
        thumbnailPath, 
        title, 
        description, 
        hashtags, 
        isHighlight, 
        onProgress, 
        onError,
        visionRequest: visionRequest);
    _setLoading(false);
    return result;
  }

  Future<Map<String, dynamic>> createLiveVision(
    String title,
    String description,
    List<String> interests,
    String thumbnailPath,
    {String accessType = 'free',
    double? priceCredits}
  ) async {
    _setLoading(true);
    final result = await _visionService.createLiveVision(
      title,
      description,
      interests,
      thumbnailPath,
      accessType: accessType,
      priceCredits: priceCredits,
    );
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

  Future<List<Vision>> getRecommendedVisions({int page = 1, String? interest}) async {
    _setLoading(true);
    try {      
      // Check if we should throttle errors (log only every 3rd failure or after 30 seconds)
      bool shouldLogError = true;
      if (_consecutiveFailures > 0 && _lastErrorTime != null) {
        final timeSinceLastError = DateTime.now().difference(_lastErrorTime!);
        shouldLogError = _consecutiveFailures % 3 == 0 || timeSinceLastError.inSeconds > 30;
      }
      
      final result = await _visionService.getRecommendedVisions(
        page: page,
        interest: interest
      );
      
      // Reset consecutive failures on success
      if (!result.containsKey('error') || result['error'] == false) {
        _consecutiveFailures = 0;
      }
      
      // This is an actual error from the server, like API errors or auth issues
      if (result.containsKey('error') && result['error'] != null && result['error'] == true) {
        final isNetworkError = result['is_network_error'] == true;
        
        if (shouldLogError) {
          if (isNetworkError) {
            print('Network error fetching recommended visions: ${result['message']}');
          } else {
            print('Server error fetching recommended visions: ${result['message']}');
          }
        }
        
        if (isNetworkError) {
          // For network errors, we throw a specific type of exception
          throw Exception('Network error: ${result['message']}');
        } else {
          // For server errors, we throw a regular exception
          throw Exception(result['message'] ?? 'Failed to fetch recommended visions');
        }
      }
      
      // Normal response with results (which might be empty)
      if (result.containsKey('results') && result['results'] is List) {
        _recommendedVisions[page] =
            (result['results'] as List).map((v) => Vision.fromJson(v)).toList();
        
        // Debug info - only log on first page to reduce spam
        if (page == 1) {
          print('Fetched ${_recommendedVisions[page]?.length ?? 0} recommended visions for page $page');
        }
        
        // Notify listeners that visions have been updated
        notifyListeners();
        
        return _recommendedVisions[page] ?? [];
      } else {
        // Empty or malformed response
        print('Empty or malformed response for visions: $result');
        return [];
      }
    } catch (e) {
      // Track consecutive errors
      _consecutiveFailures++;
      _lastErrorTime = DateTime.now();
      
      // Only log every 3rd error or if it's been 30+ seconds since last error
      bool shouldLogError = _consecutiveFailures % 3 == 0;
      if (_lastErrorTime != null) {
        final timeSinceLastError = DateTime.now().difference(_lastErrorTime!);
        shouldLogError = shouldLogError || timeSinceLastError.inSeconds > 30;
      }
      
      // Check if this is a DNS or connection error
      final errorMsg = e.toString().toLowerCase();
      final isConnectionError = errorMsg.contains('socket') || 
                               errorMsg.contains('failed host lookup') ||
                               errorMsg.contains('connection refused') ||
                               errorMsg.contains('network is unreachable') ||
                               errorMsg.contains('network error');
      
      if (shouldLogError) {
        if (isConnectionError) {
          print('Network error fetching recommended visions: $e');
        } else {
          print('Error fetching recommended visions: $e');
        }
      }
      
      // Check if this is a RangeError, which happens with empty results sometimes
      // This is not a network error - it's an empty result that's being processed incorrectly
      if (e.toString().contains('RangeError') || e.toString().contains('range')) {
        if (shouldLogError) {
          print('Caught RangeError in visions - treating as empty results');
        }
        return [];
      }
      
      // Rethrow the error so the UI can show the appropriate network error widget
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<List<Vision>> getVisionsByCreator(int creatorId, {
    int page = 1, 
    String interest = '', 
    bool clearExisting = false,
    bool isCreatorVisions = false
  }) async {
    _setLoading(true);
    _setError(null);
    
    try {
      print('VisionProvider: Fetching visions for creator $creatorId, page $page, clearExisting: $clearExisting');
      
      // Cancel any ongoing creator visions request before starting a new one
      cancelCreatorVisionsRequests();
      
      // Clear cache immediately if requested
      if (clearExisting) {
        print('VisionProvider: Clearing existing visions for creator $creatorId');
        if (!_creatorVisions.containsKey(creatorId)) {
          _creatorVisions[creatorId] = {};
        } else {
          _creatorVisions[creatorId]?.clear();
        }
        notifyListeners();
      }
      
      final result = await _visionService.getVisionsByCreator(creatorId, page: page, interest: interest, isCreatorVisions: isCreatorVisions);

      print('VisionProvider: Result: $result');
      
      if (result.containsKey('error') && result['error'] == true) {
        // Check if this is a cancellation message (not a real error)
        if (result.containsKey('message') && 
            result['message'].toString().toLowerCase().contains('cancel')) {
          print('VisionProvider: Request cancelled, not showing error');
          return [];
        }
        
        // Check if this is a pagination end (400 error)
        if (result.containsKey('pagination_end') && result['pagination_end'] == true) {
          print('VisionProvider: End of pagination detected');
          // Don't show an error UI for pagination ends
          return [];
        }
        
        // Check if this is a 400 error (likely means no more content)
        if (result.containsKey('message') && 
            result['message'].toString().contains('status code of 400')) {
          print('VisionProvider: No more content available (400 error)');
          // Still set the error but with a more user-friendly message
          _setError('No more content available');
          return [];
        }
        
        print('VisionProvider: Error fetching visions: ${result['message']}');
        _setError(result['message'] ?? 'Failed to fetch creator visions');
        return [];
      }
      
      if (!result.containsKey('results')) {
        print('VisionProvider: No results key in response: $result');
        return [];
      }
      
      // Initialize the map structure if needed
      if (!_creatorVisions.containsKey(creatorId)) {
        _creatorVisions[creatorId] = {};
      }
      
      final visions = (result['results'] as List).map((v) => Vision.fromJson(v)).toList();
      print('VisionProvider: Parsed ${visions.length} visions for creator $creatorId, page $page');
      
      // Store results in the appropriate page
      _creatorVisions[creatorId]![page] = visions;
      
      // Notify listeners that visions have been updated
      notifyListeners();
      
      // Return the parsed visions directly
      return visions;
    } catch (e) {
      final errorMessage = e.toString();
      
      // Check if this is a cancellation
      if (errorMessage.toLowerCase().contains('cancel')) {
        print('VisionProvider: Request cancelled');
        return [];
      }
      
      // Check if this is a 400 error (likely means no more content)
      if (errorMessage.contains('status code of 400')) {
        print('VisionProvider: No more content available (400 error)');
        // Set a more user-friendly error message
        _setError('No more content available');
      } else {
        print('VisionProvider: Error: $e');
        _setError('Error: $errorMessage');
      }
      
      return [];
    } finally {
      _setLoading(false);
    }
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

  // Set to keep track of visions that are currently being processed for like/dislike operations
  final Set<int> _processingLikeOperations = {};

  // Map to track the last verification time for each vision
  static final Map<int, DateTime> _lastVerificationTime = {};

  /**
   * Like or unlike a vision.
   * 
   * This method handles the logic for liking or unliking a vision. When a vision is liked:
   * - If it was previously disliked, the dislike is automatically removed
   * - If it was already liked, it will be unliked
   * 
   * The backend ensures mutual exclusivity between likes and dislikes, so a vision cannot
   * be both liked and disliked at the same time.
   * 
   * @param visionPk The primary key of the vision to like/unlike
   * @return A map containing success status, a message, and updated like/dislike counts
   */
  Future<Map<String, dynamic>> likeOrUnlikeVision(int visionPk) async {
    // Check if this vision is already being processed for a like/dislike operation
    if (_processingLikeOperations.contains(visionPk)) {
      print('Vision $visionPk is already being processed for a like/dislike operation. Skipping.');
      return {
        'success': false,
        'message': 'Operation in progress. Please try again later.',
        'likes': null,
        'dislikes': null,
      };
    }

    // Mark this vision as being processed
    _processingLikeOperations.add(visionPk);
    
    try {
      // Maximum number of retries for network failures
      const maxRetries = 2;
      int attemptCount = 0;
      
      while (attemptCount <= maxRetries) {
        try {
          final result = await _visionService.likeOrUnlikeVision(visionPk);
          
          if (result['success']) {
            // Get the response message to determine the new state
            final message = result['message'] ?? '';
            final isLiked = message.contains('liked') && !message.contains('unliked');
            
            print('VisionProvider: Like/unlike operation result - message: "$message", isLiked: $isLiked');
            
            // Update vision in all lists
            _updateVisionInLists(visionPk, (vision) {
              return Vision(
                pk: vision.pk,
                title: vision.title,
                thumbnail: vision.thumbnail,
                creator: vision.creator,
                views: vision.views,
                url: vision.url,
                likes: result['likes'] ?? 0,
                dislikes: result['dislikes'] ?? vision.dislikes,
                live: vision.live,
                aspectRatio: vision.aspectRatio,
                stereoMapping: vision.stereoMapping,
                description: vision.description,
                status: vision.status,
                isLocked: vision.isLocked,
                isLiked: isLiked,
                isDisliked: isLiked ? false : vision.isDisliked, // Reset disliked state if liked
                createdAt: vision.createdAt,
                isInteractive: vision.isInteractive,
                storyNodes: vision.storyNodes,
                interests: vision.interests,
                watchedAt: vision.watchedAt,
                commentCount: vision.commentCount,
                cameraType: vision.cameraType,
                quality: vision.quality,
                accessType: vision.accessType,
                ppvPrice: vision.ppvPrice,
                tipsReceived: vision.tipsReceived,
                tipCount: vision.tipCount,
                duration: vision.duration,
                isHighlight: vision.isHighlight,
              );
            });
          }
          
          return result;
        } catch (e) {
          attemptCount++;
          
          // If we've reached max retries, give up and return error
          if (attemptCount > maxRetries) {
            print('Error in likeOrUnlikeVision after $maxRetries retries: $e');
            return {
              'success': false,
              'message': 'Failed to update like status after multiple attempts',
              'likes': null,
              'dislikes': null,
            };
          }
          
          // Wait briefly before retrying (with exponential backoff)
          final backoffDuration = Duration(milliseconds: 300 * attemptCount);
          await Future.delayed(backoffDuration);
          
          print('Retrying likeOrUnlikeVision (attempt $attemptCount): $e');
        }
      }
      
      // This shouldn't be reached but just in case
      return {
        'success': false,
        'message': 'Failed to update like status',
        'likes': null,
        'dislikes': null,
      };
    } finally {
      // Always remove the vision from the processing set when done
      _processingLikeOperations.remove(visionPk);
    }
  }

  /**
   * Dislike or undislike a vision.
   * 
   * This method handles the logic for disliking or undisliking a vision. When a vision is disliked:
   * - If it was previously liked, the like is automatically removed
   * - If it was already disliked, it will be undisliked
   * 
   * The backend ensures mutual exclusivity between likes and dislikes, so a vision cannot
   * be both liked and disliked at the same time.
   * 
   * @param visionPk The primary key of the vision to dislike/undislike
   * @return A map containing success status, a message, and updated like/dislike counts
   */
  Future<Map<String, dynamic>> dislikeOrUndislikeVision(int visionPk) async {
    // Check if this vision is already being processed for a like/dislike operation
    if (_processingLikeOperations.contains(visionPk)) {
      print('Vision $visionPk is already being processed for a like/dislike operation. Skipping.');
      return {
        'success': false,
        'message': 'Operation in progress. Please try again later.',
        'likes': null,
        'dislikes': null,
      };
    }

    // Mark this vision as being processed
    _processingLikeOperations.add(visionPk);
    
    try {
      // Maximum number of retries for network failures
      const maxRetries = 2;
      int attemptCount = 0;
      
      while (attemptCount <= maxRetries) {
        try {
          final result = await _visionService.dislikeOrUndislikeVision(visionPk);
          
          if (result['success']) {
            // Get the response message to determine the new state
            final message = result['message'] ?? '';
            final isDisliked = message.contains('disliked') && !message.contains('undisliked');
            
            print('VisionProvider: Dislike/undislike operation result - message: "$message", isDisliked: $isDisliked');
            
            // Update vision in all lists
            _updateVisionInLists(visionPk, (vision) {
              return Vision(
                pk: vision.pk,
                title: vision.title,
                thumbnail: vision.thumbnail,
                creator: vision.creator,
                views: vision.views,
                url: vision.url,
                likes: result['likes'] ?? vision.likes,
                dislikes: result['dislikes'] ?? 0,
                live: vision.live,
                aspectRatio: vision.aspectRatio,
                stereoMapping: vision.stereoMapping,
                description: vision.description,
                status: vision.status,
                isLocked: vision.isLocked,
                isLiked: isDisliked ? false : vision.isLiked, // Reset liked state if disliked
                isDisliked: isDisliked,
                createdAt: vision.createdAt,
                isInteractive: vision.isInteractive,
                storyNodes: vision.storyNodes,
                interests: vision.interests,
                watchedAt: vision.watchedAt,
                commentCount: vision.commentCount,
                cameraType: vision.cameraType,
                quality: vision.quality,
                accessType: vision.accessType,
                ppvPrice: vision.ppvPrice,
                tipsReceived: vision.tipsReceived,
                tipCount: vision.tipCount,
                duration: vision.duration,
                isHighlight: vision.isHighlight,
              );
            });
          }
          
          return result;
        } catch (e) {
          attemptCount++;
          
          // If we've reached max retries, give up and return error
          if (attemptCount > maxRetries) {
            print('Error in dislikeOrUndislikeVision after $maxRetries retries: $e');
            return {
              'success': false,
              'message': 'Failed to update dislike status after multiple attempts',
              'likes': null,
              'dislikes': null,
            };
          }
          
          // Wait briefly before retrying (with exponential backoff)
          final backoffDuration = Duration(milliseconds: 300 * attemptCount);
          await Future.delayed(backoffDuration);
          
          print('Retrying dislikeOrUndislikeVision (attempt $attemptCount): $e');
        }
      }
      
      // This shouldn't be reached but just in case
      return {
        'success': false,
        'message': 'Failed to update dislike status',
        'likes': null,
        'dislikes': null,
      };
    } finally {
      // Always remove the vision from the processing set when done
      _processingLikeOperations.remove(visionPk);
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

  Future<List<Vision>> getTrendingVisions({
    int page = 1,
    String? interest
  }) async {
    _setLoading(true);
    try {
      final result = await _visionService.getTrendingVisions(
        page: page,
        interest: interest
      );
      if (!result.containsKey('error')) {
        _trendingVisions[page] =
            (result['results'] as List).map((v) => Vision.fromJson(v)).toList();
            
        // Notify listeners that visions have been updated
        notifyListeners();
      }
      return _trendingVisions[page] ?? [];
    } catch (e) {
      print('Error fetching trending visions: $e');
      return _trendingVisions[page] ?? [];
    } finally {
      _setLoading(false);
    }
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
    print('VisionProvider: Updating vision $visionPk in all lists');
    int updatedCount = 0;
    
    void updateInMap(Map<int, List<Vision>> map, String mapName) {
      map.forEach((key, list) {
        final index = list.indexWhere((v) => v.pk == visionPk);
        if (index != -1) {
          final oldVision = list[index];
          final newVision = updateFunction(oldVision);
          list[index] = newVision;
          updatedCount++;
          
          // Log like/dislike state changes for debugging
          if (oldVision.isLiked != newVision.isLiked) {
            print('VisionProvider: Vision $visionPk like state changed from ${oldVision.isLiked} to ${newVision.isLiked} in $mapName[$key]');
          }
          if (oldVision.isDisliked != newVision.isDisliked) {
            print('VisionProvider: Vision $visionPk dislike state changed from ${oldVision.isDisliked} to ${newVision.isDisliked} in $mapName[$key]');
          }
          if (oldVision.likes != newVision.likes) {
            print('VisionProvider: Vision $visionPk likes count changed from ${oldVision.likes} to ${newVision.likes} in $mapName[$key]');
          }
        }
      });
    }

    // Check if vision exists in search results
    final searchIndex = _searchResults.indexWhere((v) => v.pk == visionPk);
    if (searchIndex != -1) {
      final oldVision = _searchResults[searchIndex];
      final newVision = updateFunction(oldVision);
      _searchResults[searchIndex] = newVision;
      updatedCount++;
      
      if (oldVision.isLiked != newVision.isLiked) {
        print('VisionProvider: Vision $visionPk like state changed from ${oldVision.isLiked} to ${newVision.isLiked} in _searchResults');
      }
      if (oldVision.isDisliked != newVision.isDisliked) {
        print('VisionProvider: Vision $visionPk dislike state changed from ${oldVision.isDisliked} to ${newVision.isDisliked} in _searchResults');
      }
    }

    updateInMap(_recommendedVisions, "_recommendedVisions");
    updateInMap(_trendingVisions, "_trendingVisions");
    updateInMap(_subscriptionVisions, "_subscriptionVisions");
    updateInMap(_ppvVisions, "_ppvVisions");
    updateInMap(_creatorTopPOVs, "_creatorTopPOVs");
    
    _creatorVisions.forEach((creatorId, pageMap) {
      updateInMap(pageMap, "_creatorVisions[$creatorId]");
    });
    
    _interestVisions.forEach((interest, pageMap) {
      updateInMap(pageMap, "_interestVisions[$interest]");
    });

    print('VisionProvider: Updated vision $visionPk in $updatedCount locations');
    
    // Always notify listeners to ensure UI updates
    notifyListeners();
  }

  Vision? getVisionFromAllLists(int visionPk) {
    // Helper function to search in a map of lists
    Vision? findInMap(Map<int, List<Vision>> map) {
      for (var list in map.values) {
        final found = list.where((v) => v.pk == visionPk).toList();
        if (found.isNotEmpty) return found.first;
      }
      return null;
    }

    // Search in all lists
    return findInMap(_recommendedVisions) ??
           findInMap(_trendingVisions) ??
           findInMap(_subscriptionVisions) ??
           _creatorVisions.values
               .expand((map) => map.values)
               .expand((list) => list)
               .where((v) => v.pk == visionPk)
               .firstOrNull;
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
    String? googleDriveUrl,
    String? googleDriveAuthToken,
    bool isHighlight = false,
    String aspectRatio = '16:9',
    String stereoMapping = 'Normal',
    VisionRequest? visionRequest,
  }) async {
    final task = VisionUploadTask(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      videoFile: videoFile,
      thumbnailFile: thumbnailFile,
      title: title,
      description: description,
      hashtags: hashtags,
      isHighlight: isHighlight,
      aspectRatio: aspectRatio,
      stereoMapping: stereoMapping,
      googleDriveUrl: googleDriveUrl,
      googleDriveAuthToken: googleDriveAuthToken,
      visionRequest: visionRequest
    );
    await _uploadQueueService.addToQueue(task);
    notifyListeners();
  }

  Future<void> loadDraftVisions() async {
    final box = await Hive.openBox<DraftVision>('draft_visions');
    _draftVisions = box.values.toList();
    print('Draft visions loaded: ${_draftVisions.length}');
    notifyListeners();
  }

  Future<void> saveDraftVision(DraftVision draft) async {
    final box = await Hive.openBox<DraftVision>('draft_visions');
    await box.add(draft);
    _draftVisions = box.values.toList();
    notifyListeners();
  }

  Future<void> deleteDraftVision(DraftVision draft) async {
    final box = await Hive.openBox<DraftVision>('draft_visions');
    await draft.delete();
    _draftVisions = box.values.toList();
    notifyListeners();
  }

  Future<bool> deleteVision(Vision vision) async {
    try {
      // Find the vision in all lists
      _updateVisionInLists(vision.pk, (v) {
        v.isDeleting = true;
        return v;
      });
      notifyListeners();

      final response = await _visionService.deleteVision(vision.pk);
      
      if (response.containsKey('error')) {
        // Revert the isDeleting flag if there was an error
        _updateVisionInLists(vision.pk, (v) {
          v.isDeleting = false;
          return v;
        });
        notifyListeners();
        return false;
      }
      
      // Remove the vision from all lists
      void removeFromMap(Map<int, List<Vision>> map) {
        map.forEach((key, list) {
          list.removeWhere((v) => v.pk == vision.pk);
        });
      }

      removeFromMap(_recommendedVisions);
      removeFromMap(_trendingVisions);
      removeFromMap(_subscriptionVisions);
      removeFromMap(_ppvVisions);
      removeFromMap(_creatorTopPOVs);
      
      // Remove from creator visions
      _creatorVisions.forEach((creatorId, pageMap) {
        removeFromMap(pageMap);
      });
      
      // Remove from interest visions
      _interestVisions.forEach((interest, pageMap) {
        removeFromMap(pageMap);
      });
      
      notifyListeners();
      return true;
    } catch (e) {
      print('Error deleting vision: $e');
      // Revert the isDeleting flag if there was an error
      _updateVisionInLists(vision.pk, (v) {
        v.isDeleting = false;
        return v;
      });
      notifyListeners();
      return false;
    }
  }

  Future<List<Vision>> getFilteredVisions({
    required int creatorId,
    DateTime? startDate,
    DateTime? endDate,
    bool draftsOnly = false,
    String sortBy = 'Newest',
    String? searchQuery,
    List<String> hashtags = const [],
    int page = 1,
    bool clearExisting = true,
  }) async {
    _setLoading(true);
    _setError(null);
    
    try {
      print('VisionProvider: Filtering visions for creator $creatorId');
      print('VisionProvider: Search query: "$searchQuery", clearExisting: $clearExisting');
      print('VisionProvider: Hashtags: $hashtags, page: $page');
      
      // Cancel any ongoing creator visions request before starting a new one
      cancelCreatorVisionsRequests();
      
      // Clear cache immediately if requested
      if (clearExisting) {
        print('VisionProvider: Clearing existing visions for creator $creatorId');
        if (!_creatorVisions.containsKey(creatorId)) {
          _creatorVisions[creatorId] = {};
        } else {
          _creatorVisions[creatorId]?.clear();
        }
        notifyListeners();
      }
      
      if (draftsOnly) {
        await loadDraftVisions();
        List<Vision> draftAsVisions = _draftVisions.map((draft) => Vision(
          pk: draft.key,
          title: draft.title,
          thumbnail: draft.thumbnailPath,
          creator: null,
          views: 0,
          url: draft.videoPath,
          likes: 0,
          live: false,
          aspectRatio: draft.aspectRatio,
          stereoMapping: draft.stereoMapping,
          description: draft.description,
          status: 'draft',
          isLocked: false,
          isLiked: false,
          createdAt: draft.createdAt,
          isInteractive: draft.storyNodes != null,
          storyNodes: draft.storyNodes,
          interests: draft.hashtags,
        )).toList();

        if (searchQuery != null && searchQuery.isNotEmpty) {
          draftAsVisions = draftAsVisions.where((vision) => 
            vision.title.toLowerCase().contains(searchQuery.toLowerCase()) ||
            vision.description.toLowerCase().contains(searchQuery.toLowerCase())
          ).toList();
        }

        if (hashtags.isNotEmpty) {
          draftAsVisions = draftAsVisions.where((vision) => 
            vision.interests?.any((interest) => hashtags.contains(interest)) ?? false
          ).toList();
        }

        if (startDate != null) {
          draftAsVisions = draftAsVisions.where((vision) => 
            vision.createdAt.isAfter(startDate)
          ).toList();
        }

        if (endDate != null) {
          draftAsVisions = draftAsVisions.where((vision) => 
            vision.createdAt.isBefore(endDate)
          ).toList();
        }

        switch (sortBy) {
          case 'Newest':
            draftAsVisions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            break;
          case 'Oldest':
            draftAsVisions.sort((a, b) => a.createdAt.compareTo(b.createdAt));
            break;
          default:
            draftAsVisions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        }

        return draftAsVisions;
      }

      print('VisionProvider: Calling API for filtered visions with search: "$searchQuery"');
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
      
      print('VisionProvider: API response received: ${result.containsKey('error') ? 'Error' : 'Success'}');
      
      if (result.containsKey('error') && result['error'] == true) {
        // Check if this is a cancellation message (not a real error)
        if (result.containsKey('message') && 
            result['message'].toString().toLowerCase().contains('cancel')) {
          print('VisionProvider: Request cancelled, not showing error');
          return [];
        }
        
        // Check if this is a pagination end (400 error)
        if (result.containsKey('pagination_end') && result['pagination_end'] == true) {
          print('VisionProvider: End of pagination detected');
          // Don't show an error UI for pagination ends
          return [];
        }
        
        // Check if this is a 400 error (likely means no more content)
        if (result.containsKey('message') && 
            result['message'].toString().contains('status code of 400')) {
          print('VisionProvider: No more content available (400 error)');
          // Still set the error but with a more user-friendly message
          _setError('No more content available');
          return [];
        }
        
        _setError(result['message'] ?? 'An error occurred while fetching visions');
        return [];
      }

      if (!result.containsKey('results')) {
        print('VisionProvider: No results key in response');
        return [];
      }

      // Initialize the map structure if needed
      if (!_creatorVisions.containsKey(creatorId)) {
        _creatorVisions[creatorId] = {};
      }
      
      // Parse visions
      final visions = (result['results'] as List).map((v) => Vision.fromJson(v)).toList();
      print('VisionProvider: Parsed ${visions.length} filtered visions for query "$searchQuery"');
      
      // Store results in the appropriate page
      _creatorVisions[creatorId]![page] = visions;
      
      // Notify listeners that data has changed
      notifyListeners();
      
      // Return the parsed visions directly instead of going through the cache again
      return visions;
    } catch (e) {
      final errorMessage = e.toString();
      
      // Check if this is a cancellation
      if (errorMessage.toLowerCase().contains('cancel')) {
        print('VisionProvider: Request cancelled');
        return [];
      }
      
      // Check if this is a 400 error (likely means no more content)
      if (errorMessage.contains('status code of 400')) {
        print('VisionProvider: No more content available (400 error)');
        // Set a more user-friendly error message
        _setError('No more content available');
      } else {
        print('VisionProvider: Error: $e');
        _setError('Error: $errorMessage');
      }
      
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

  Future<Map<String, dynamic>> createHighlight(
    int originalVisionId,
    Duration startTime,
    Duration endTime,
    String accessType,
  ) async {
    _setLoading(true);
    try {
      final result = await _visionService.createHighlight(
        originalVisionId,
        startTime,
        endTime,
        accessType,
      );
      
      if (!result.containsKey('error')) {
        // Add to encoding visions if successful
        if (result['vision'] != null) {
          _encodingVisions.add(Vision.fromJson(result['vision']));
          notifyListeners();
        }
      }
      
      _setLoading(false);
      return result;
    } catch (e) {
      _setLoading(false);
      return {'error': true, 'message': 'Failed to create highlight: $e'};
    }
  }

  Future<Map<String, dynamic>> createVisionRequest({
    required int creatorId,
    required String title,
    required String description,
    double? budget,
    DateTime? deadline,
  }) async {
    _setLoading(true);
    _setError(null);
    
    try {
      final result = await _visionService.createVisionRequest(
        creatorId: creatorId,
        title: title,
        description: description,
        budget: budget,
        deadline: deadline,
      );
      
      if (result.containsKey('error')) {
        _setError(result['message'] ?? 'Failed to create vision request');
        return {
          'success': false,
          'message': result['message'] ?? 'Failed to create vision request'
        };
      }
      
      return {
        'success': true,
        'message': 'Vision request created successfully',
        'request_id': result['request_id']
      };
    } catch (error) {
      _setError('Failed to create vision request: $error');
      return {
        'success': false,
        'message': 'Failed to create vision request: $error'
      };
    } finally {
      _setLoading(false);
    }
  }

  Future<List<VisionRequest>> getCreatorVisionRequests(
    int creatorId, {
    String? status,
    DateTime? startDate,
    DateTime? endDate,
    int page = 1,
  }) async {
    _setLoading(true);
    _setError(null);
    
    try {
      final result = await _visionService.getCreatorVisionRequests(
        creatorId,
        status: status,
        startDate: startDate,
        endDate: endDate,
        page: page,
      );
      
      if (result.containsKey('error')) {
        _setError(result['message'] ?? 'Failed to fetch side quests');
        return [];
      }
      
      return (result['results'] as List)
          .map((v) => VisionRequest.fromJson(v))
          .toList();
    } catch (error) {
      _setError('Failed to fetch side quests: $error');
      return [];
    } finally {
      _setLoading(false);
    }
  }

  Future<Map<String, dynamic>> cancelVisionRequest(int requestId) async {
    _setLoading(true);
    _setError(null);
    
    try {
      final result = await _visionService.cancelVisionRequest(requestId);
      
      if (result.containsKey('error')) {
        _setError(result['message'] ?? 'Failed to cancel vision request');
        return {
          'success': false,
          'message': result['message'] ?? 'Failed to cancel vision request'
        };
      }
      
      return {
        'success': true,
        'message': 'Vision request cancelled successfully',
        'request': result['request']
      };
    } catch (error) {
      _setError('Failed to cancel vision request: $error');
      return {
        'success': false,
        'message': 'Failed to cancel vision request: $error'
      };
    } finally {
      _setLoading(false);
    }
  }

  Future<Map<String, dynamic>> respondToVisionRequest(int requestId, String response) async {
    _setLoading(true);
    _setError(null);
    
    try {
      final result = await _visionService.respondToVisionRequest(requestId, response);
      
      if (result.containsKey('error')) {
        _setError(result['message'] ?? 'Failed to respond to vision request');
        return {
          'success': false,
          'message': result['message'] ?? 'Failed to respond to vision request'
        };
      }
      
      return {
        'success': true,
        'message': result['message'] ?? 'Vision request updated successfully'
      };
    } catch (error) {
      _setError('Failed to respond to vision request: $error');
      return {
        'success': false,
        'message': 'Failed to respond to vision request: $error'
      };
    } finally {
      _setLoading(false);
    }
  }

  Future<List<Vision>> fetchPrivateVisions(int creatorId, {int page = 1}) async {
    _setLoading(true);
    _setError(null);

    try {
      final result = await _visionService.fetchPrivateVisions(creatorId, page: page);

      if (result.containsKey('error')) {
        _setError(result['message'] ?? 'Failed to fetch private visions');
        return [];
      }

      return (result['results'] as List).map((v) => Vision.fromJson(v)).toList();
    } catch (error) {
      _setError('Failed to fetch private visions: $error');
      return [];
    } finally {
      _setLoading(false);
    }
  }

  Future<List<Vision>> getHighlightedVisions(int creatorId, {int page = 1}) async {
    _setLoading(true);
    _setError(null);

    try {
      final result = await _visionService.getHighlightedVisions(creatorId, page: page);

      if (result.containsKey('error')) {
        _setError(result['message'] ?? 'Failed to fetch highlighted visions');
        return [];
      }

      return (result['results'] as List).map((v) => Vision.fromJson(v)).toList();
    } catch (error) {
      _setError('Failed to fetch highlighted visions: $error');
      return [];
    } finally {
      _setLoading(false);
    }
  }

  Future<List<Vision>> fetchPPVVisions({int page = 1}) async {
    _setLoading(true);
    _setError(null);

    print('Fetching PPV visions: $page');

    try {
      final result = await _visionService.getPPVVisions(page: page);

      print('PPV visions: $result');

      if (result.containsKey('error')) {
        final errorMessage = result['message'] ?? 'Failed to fetch PPV visions';
        _setError(errorMessage);
        throw Exception(errorMessage);
      }

      _ppvVisions[page] = (result['results'] as List).map((v) => Vision.fromJson(v)).toList();
      notifyListeners();
      return _ppvVisions[page] ?? [];
    } catch (error) {
      final errorMessage = error is Exception ? error.toString() : 'Failed to fetch PPV visions: $error';
      _setError(errorMessage);
      throw Exception(errorMessage);
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> checkBanStatus() async {
    try {
      final result = await _visionService.checkBanStatus();
      
      if (!result.containsKey('error')) {
        _isBanned = result['is_banned'] ?? false;
        _banDetails = result['ban_details'];
        notifyListeners();
        return _isBanned;
      }
      return false;
    } catch (error) {
      print('Error checking ban status: $error');
      return false;
    }
  }

  Future<Vision?> getLatestLiveVision(int creatorId) async {
    _setLoading(true);
    _setError(null);

    try {
      final result = await _visionService.getLatestLiveVision(creatorId);
      
      if (!result.containsKey('error') && result['vision'] != null) {
        _latestLiveVision = Vision.fromJson(result['vision']);
        notifyListeners();
        return _latestLiveVision;
      }
      
      _latestLiveVision = null;
      notifyListeners();
      return null;
    } catch (error) {
      print('Error fetching latest live vision: $error');
      _setError('Failed to fetch latest live vision: $error');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  Future<Map<String, dynamic>> purchasePayPerView(int visionPk) async {
    _setLoading(true);
    _setError(null);
    
    try {
      final result = await _visionService.purchasePayPerView(visionPk);
      
      if (result.containsKey('error')) {
        _setError(result['message'] ?? 'Failed to purchase vision');
        return {
          'success': false,
          'message': result['message'] ?? 'Failed to purchase vision'
        };
      }
      
      // Update vision in all lists to reflect purchase
      _updateVisionInLists(visionPk, (vision) {
        return Vision(
          pk: vision.pk,
          title: vision.title,
          thumbnail: vision.thumbnail,
          creator: vision.creator,
          views: vision.views,
          url: vision.url,
          likes: vision.likes,
          live: vision.live,
          aspectRatio: vision.aspectRatio,
          stereoMapping: vision.stereoMapping,
          description: vision.description,
          status: vision.status,
          isLocked: false, // Vision is now unlocked
          isLiked: vision.isLiked,
          createdAt: vision.createdAt,
          isInteractive: vision.isInteractive,
          storyNodes: vision.storyNodes,
          interests: vision.interests,
          watchedAt: vision.watchedAt,
          commentCount: vision.commentCount,
          cameraType: vision.cameraType,
          quality: vision.quality,
          accessType: vision.accessType,
          ppvPrice: vision.ppvPrice,
        );
      });
      
      return {
        'success': true,
        'message': result['message'] ?? 'Vision purchased successfully'
      };
    } catch (error) {
      _setError('Failed to purchase vision: $error');
      return {
        'success': false,
        'message': 'Failed to purchase vision: $error'
      };
    } finally {
      _setLoading(false);
    }
  }

  // Updates a vision's data after purchase by fetching the latest information and updating all lists
  Future<bool> updateVisionAfterPurchase(int visionPk) async {
    try {
      final visionInfo = await getVisionInfo(visionPk);
      
      if (visionInfo.containsKey('error') || !visionInfo.containsKey('vision')) {
        return false;
      }
      
      final updatedVisionData = visionInfo['vision'];
      final updatedVision = Vision.fromJson(updatedVisionData);
      
      // Update vision in all lists to reflect purchase
      _updateVisionInLists(visionPk, (vision) => updatedVision);
      
      return true;
    } catch (error) {
      print('Error updating vision after purchase: $error');
      return false;
    }
  }

  // Increments the view count for a vision locally
  void incrementViewCount(int visionPk) {
    _updateVisionInLists(visionPk, (vision) {
      return Vision(
        pk: vision.pk,
        title: vision.title,
        thumbnail: vision.thumbnail,
        creator: vision.creator,
        views: vision.views + 1, // Increment the view count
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
        isHighlight: vision.isHighlight,
        storyNodes: vision.storyNodes,
        interests: vision.interests,
        watchedAt: DateTime.now(), // Update the watched time
        commentCount: vision.commentCount,
        cameraType: vision.cameraType,
        quality: vision.quality,
        accessType: vision.accessType,
        ppvPrice: vision.ppvPrice,
        tipsReceived: vision.tipsReceived,
        tipCount: vision.tipCount,
        duration: vision.duration,
      );
    });
  }

  // Updates the duration for a vision locally and persists it to the server
  // This ensures other users don't need to recalculate it
  void updateVisionDuration(int visionPk, int durationInSeconds) {
    debugPrint('Updating vision $visionPk duration to $durationInSeconds seconds');
    
    // Update the duration in all local lists immediately
    _updateVisionInLists(visionPk, (vision) {
      return Vision(
        pk: vision.pk,
        title: vision.title,
        thumbnail: vision.thumbnail,
        creator: vision.creator,
        views: vision.views,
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
        isHighlight: vision.isHighlight,
        storyNodes: vision.storyNodes,
        interests: vision.interests,
        watchedAt: vision.watchedAt,
        commentCount: vision.commentCount,
        cameraType: vision.cameraType,
        quality: vision.quality,
        accessType: vision.accessType,
        ppvPrice: vision.ppvPrice,
        tipsReceived: vision.tipsReceived,
        tipCount: vision.tipCount,
        duration: durationInSeconds,
      );
    });
    
    // Also send the duration to the backend to persist it permanently
    // This ensures all other users will get the duration immediately
    debugPrint('Persisting duration to server for vision $visionPk');
    _visionService.updateVisionDuration(visionPk, durationInSeconds).then((success) {
      if (success) {
        debugPrint('✅ Successfully persisted vision duration to server for vision $visionPk');
      } else {
        debugPrint('❌ Failed to persist vision duration to server for vision $visionPk - will retry on next view');
      }
    }).catchError((error) {
      debugPrint('❌ Error persisting vision duration for vision $visionPk: $error');
    });
  }

  Future<List<Vision>> getCreatorTopPOVs(int creatorId, {int limit = 10}) async {
    print('VisionProvider.getCreatorTopPOVs: Starting for creator $creatorId');
    _setLoading(true);
    _setError(null);
    
    try {
      print('VisionProvider: Making API call to fetch top POVs for creator $creatorId');
      final result = await _visionService.getCreatorTopPOVs(creatorId, limit: limit);
      print('VisionProvider: API call completed with result keys: ${result.keys.toList()}');
      
      if (result.containsKey('error')) {
        print('VisionProvider: Error fetching top POVs: ${result['message']}');
        _setError(result['message'] ?? 'Failed to fetch top POVs');
        return [];
      }
      
      // Check if results key exists and is not null
      if (!result.containsKey('results') || result['results'] == null) {
        print('VisionProvider: No results key in response or results is null');
        // This is not an error, just an empty result
        _creatorTopPOVs[creatorId] = [];
        notifyListeners();
        return [];
      }
      
      print('VisionProvider: Processing ${(result['results'] as List).length} results');
      final topPOVs = (result['results'] as List).map((v) => Vision.fromJson(v)).toList();
      print('VisionProvider: Parsed ${topPOVs.length} top POVs');
      
      // Always store the result, even if empty
      _creatorTopPOVs[creatorId] = topPOVs;
      
      // Notify listeners that top POVs have been updated
      notifyListeners();
      print('VisionProvider: getCreatorTopPOVs completed successfully');
      
      return topPOVs;
    } catch (error, stackTrace) {
      print('VisionProvider: Exception fetching top POVs: $error');
      print('Stack trace: $stackTrace');
      _setError('Failed to fetch top POVs: $error');
      return [];
    } finally {
      _setLoading(false);
    }
  }

  // Search-related properties
  List<Vision> _searchResults = [];
  bool _searchHasMorePages = false;
  int _currentSearchPage = 1;

  // Getters for search results
  List<Vision> get searchResults => _searchResults;
  bool get searchHasMorePages => _searchHasMorePages;
  int get currentSearchPage => _currentSearchPage;

  // Helper methods for search results
  void _setSearchResults(List<Vision> visions) {
    _searchResults = visions;
    notifyListeners();
  }

  // Helper methods for pagination in WatchVisionScreen
  int getHighestTrendingPage() {
    if (_trendingVisions.isEmpty) return 1;
    return _trendingVisions.keys.reduce((a, b) => a > b ? a : b);
  }

  int getHighestRecommendedPage() {
    if (_recommendedVisions.isEmpty) return 1;
    return _recommendedVisions.keys.reduce((a, b) => a > b ? a : b);
  }

  // Expose the trending and recommended visions maps more directly
  List<Vision> getTrendingVisionsByPage(int page) => _trendingVisions[page] ?? [];
  List<Vision> getRecommendedVisionsByPage(int page) => _recommendedVisions[page] ?? [];

  List<Vision> getAllTrendingVisions() {
    return _trendingVisions.values.expand((list) => list).toList();
  }

  List<Vision> getAllRecommendedVisions() {
    return _recommendedVisions.values.expand((list) => list).toList();
  }

  Future<List<Vision>> searchVisions(String query,
      {String? interest, int page = 1, bool clearExisting = true}) async {
    if (clearExisting) {
      _setLoading(true);
      _setError(null);
      _setSearchResults([]);
    }
    
    try {
      print('Searching visions with query: "$query", page: $page, clearExisting: $clearExisting');
      
      // Cancel any ongoing search requests
      cancelSearchRequests();
      
      final result = await _visionService.searchVisions(query, interest: interest, page: page);
      
      if (result['error'] == true) {
        // Check if this is a cancellation error
        if (result['message'] != null && result['message'].toString().toLowerCase().contains('cancel')) {
          print('Search request was cancelled: ${result['message']}');
          return [];
        }
        
        _setError(result['message']);
        return [];
      }

      final List<Vision> newVisions = (result['results'] as List)
          .map((visionData) => Vision.fromJson(visionData))
          .toList();

      // Filter out duplicates when appending to existing results
      if (clearExisting) {
        _setSearchResults(newVisions);
      } else {
        // Create a set of existing IDs to check against
        final Set<int> existingIds = _searchResults.map((v) => v.pk).toSet();
        // Only add visions that don't already exist
        final List<Vision> uniqueNewVisions = newVisions.where((v) => !existingIds.contains(v.pk)).toList();
        
        print('Adding ${uniqueNewVisions.length} unique new visions (filtered out ${newVisions.length - uniqueNewVisions.length} duplicates)');
        _setSearchResults([..._searchResults, ...uniqueNewVisions]);
      }

      _searchHasMorePages = result['next'] != null;
      _currentSearchPage = page;

      // Return the current state of search results, not just the new visions
      // This ensures the UI and provider are in sync
      return clearExisting ? newVisions : _searchResults;
    } catch (error) {
      // Check if this is a cancellation error
      if (error.toString().toLowerCase().contains('cancel')) {
        print('Search request was cancelled with exception: $error');
        return [];
      }
      
      _setError('Error searching visions: $error');
      return [];
    } finally {
      // Only update loading state if the operation wasn't cancelled
      if (!isCancelledError()) {
        _setLoading(false);
      }
    }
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

  /**
   * Verifies and fixes the like/dislike state for a vision by fetching the latest
   * state from the server. This is useful to ensure the UI state is in sync with the backend.
   * 
   * @param visionPk The primary key of the vision to verify
   * @return A boolean indicating if any state was fixed
   */
  Future<bool> verifyLikeDislikeState(int visionPk) async {
    print('VisionProvider: Verifying like/dislike state for vision $visionPk');
    
    // Add a rate limit to prevent too frequent verification calls
    // This helps prevent server overload during rapid UI changes
    final now = DateTime.now();
    
    // Don't verify more than once per second for the same vision
    if (_lastVerificationTime.containsKey(visionPk)) {
      final timeSinceLastVerification = now.difference(_lastVerificationTime[visionPk]!);
      if (timeSinceLastVerification < const Duration(seconds: 1)) {
        print('VisionProvider: Skipping verification for vision $visionPk - last check was ${timeSinceLastVerification.inMilliseconds}ms ago');
        return false;
      }
    }
    
    // Update verification timestamp
    _lastVerificationTime[visionPk] = now;
    
    try {
      // Get the current vision from the provider
      final localVision = getVisionFromAllLists(visionPk);
      if (localVision == null) {
        print('VisionProvider: Vision $visionPk not found in any lists');
        return false;
      }
      
      // Maximum number of retries for network failures
      const maxRetries = 1;
      int attemptCount = 0;
      
      while (attemptCount <= maxRetries) {
        try {
          // Fetch the latest info from the server
          final result = await getVisionInfo(visionPk);
          if (result.containsKey('error') || !result.containsKey('vision')) {
            print('VisionProvider: Failed to fetch vision info from server: ${result['message']}');
            
            // Try again if we haven't hit the max retries
            attemptCount++;
            if (attemptCount <= maxRetries) {
              print('VisionProvider: Retrying verification (attempt $attemptCount)');
              await Future.delayed(Duration(milliseconds: 300 * attemptCount));
              continue;
            }
            
            return false;
          }
          
          // Parse the server vision data
          final serverVision = Vision.fromJson(result['vision']);
          
          // Check if there's a mismatch
          bool needsUpdate = false;
          String updateReason = '';
          
          if (localVision.isLiked != serverVision.isLiked) {
            needsUpdate = true;
            updateReason += 'Like state mismatch (local: ${localVision.isLiked}, server: ${serverVision.isLiked}). ';
          }
          
          if (localVision.isDisliked != serverVision.isDisliked) {
            needsUpdate = true;
            updateReason += 'Dislike state mismatch (local: ${localVision.isDisliked}, server: ${serverVision.isDisliked}). ';
          }
          
          if (localVision.likes != serverVision.likes) {
            needsUpdate = true;
            updateReason += 'Like count mismatch (local: ${localVision.likes}, server: ${serverVision.likes}). ';
          }
          
          if (localVision.dislikes != serverVision.dislikes) {
            needsUpdate = true;
            updateReason += 'Dislike count mismatch (local: ${localVision.dislikes}, server: ${serverVision.dislikes}). ';
          }
          
          if (needsUpdate) {
            print('VisionProvider: Fixing state inconsistency for vision $visionPk: $updateReason');
            
            // Update vision in all lists
            _updateVisionInLists(visionPk, (vision) {
              return Vision(
                pk: vision.pk,
                title: vision.title,
                thumbnail: vision.thumbnail,
                creator: vision.creator,
                views: vision.views,
                url: vision.url,
                likes: serverVision.likes,
                dislikes: serverVision.dislikes,
                live: vision.live,
                aspectRatio: vision.aspectRatio,
                stereoMapping: vision.stereoMapping,
                description: vision.description,
                status: vision.status,
                isLocked: vision.isLocked,
                isLiked: serverVision.isLiked,
                isDisliked: serverVision.isDisliked,
                createdAt: vision.createdAt,
                isInteractive: vision.isInteractive,
                storyNodes: vision.storyNodes,
                interests: vision.interests,
                watchedAt: vision.watchedAt,
                commentCount: vision.commentCount,
                cameraType: vision.cameraType,
                quality: vision.quality,
                accessType: vision.accessType,
                ppvPrice: vision.ppvPrice,
                tipsReceived: vision.tipsReceived,
                tipCount: vision.tipCount,
                duration: vision.duration,
                isHighlight: vision.isHighlight,
              );
            });
            
            return true;
          } else {
            print('VisionProvider: Vision $visionPk like/dislike state is already in sync');
            return false;
          }
        } catch (e) {
          // Increment attempt counter
          attemptCount++;
          
          // If we've reached max retries, give up and log the error
          if (attemptCount > maxRetries) {
            print('VisionProvider: Error verifying like/dislike state after $maxRetries retries: $e');
            return false;
          }
          
          // Wait briefly before retrying
          await Future.delayed(Duration(milliseconds: 300 * attemptCount));
          print('VisionProvider: Retrying verification after error: $e');
        }
      }
      
      // This should never be reached due to the return statements in the loop
      return false;
    } catch (e) {
      print('VisionProvider: Error verifying like/dislike state: $e');
      return false;
    }
  }
}
