import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pov/models/echo_chambers/discussion_topic.dart';
import 'package:pov/models/echo_chambers/post.dart';
import 'package:pov/models/echo_chambers/user.dart';
import 'package:pov/models/echo_chambers/reaction.dart';
import 'package:pov/models/echo_chambers/media_attachment.dart';
import 'package:pov/services/echo_chambers_service.dart';

/// Provider class to manage Echo Chambers data with offline support
/// This allows the feature to work with or without a backend
class EchoChambersProvider extends ChangeNotifier {
  bool _isInitialized = false;
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';
  
  List<DiscussionTopic> _topics = [];
  Map<String, List<Post>> _postsCache = {};
  Map<String, DiscussionTopic> _topicDetailsCache = {};
  List<String> _joinedTopicIds = [];
  List<Post> _feedPosts = []; // Added for reaction updates
  
  final EchoChambersService _echoChambersService;
  
  // Constructor with required service
  EchoChambersProvider(this._echoChambersService);
  
  // Getters
  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;
  bool get hasError => _hasError;
  String get errorMessage => _errorMessage;
  List<DiscussionTopic> get topics => _topics;
  List<DiscussionTopic> get joinedTopics => 
      _topics.where((topic) => _joinedTopicIds.contains(topic.id)).toList();
  List<DiscussionTopic> get featuredTopics => 
      _topics.where((topic) => topic.isFeatured).toList();
  List<Post> get feedPosts => _feedPosts;

  // Initialize the provider
  Future<void> initialize() async {
    print('EchoChambersProvider - Initializing');
    if (_isInitialized) {
      print('EchoChambersProvider - Already initialized, skipping');
      return;
    }
    
    await _loadCachedData();
    
    if (_topics.isEmpty) {
      print('EchoChambersProvider - No cached topics found, fetching from service');
      await fetchTopics();
    } else {
      print('EchoChambersProvider - Loaded ${_topics.length} topics from cache');
      _isLoading = false;
      notifyListeners();
    }
    
    _isInitialized = true;
    print('EchoChambersProvider - Initialization complete');
    notifyListeners();
  }
  
  // Set error message
  void _setError(String message) {
    _hasError = true;
    _errorMessage = message;
    notifyListeners();
  }
  
  // Load data from local storage (shared preferences)
  Future<void> _loadCachedData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Load joined topic IDs
      final joinedTopicsJson = prefs.getStringList('echo_chambers_joined_topics') ?? [];
      _joinedTopicIds = joinedTopicsJson;
      
      // Load topics from local storage
      final topicsJson = prefs.getString('echo_chambers_topics');
      if (topicsJson != null) {
        final List<dynamic> topicsData = jsonDecode(topicsJson);
        _topics = topicsData
            .map((data) => DiscussionTopic.fromJson(data))
            .toList();
      }
      
      // Merge joined status with loaded topics
      _mergeJoinedStatus();
      
    } catch (e) {
      print('Error loading cached Echo Chambers data: $e');
      // If there's an error loading cached data, we'll fetch fresh data
    }
  }
  
  // Save data to local storage (shared preferences)
  Future<void> _saveCachedData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Save joined topic IDs
      await prefs.setStringList('echo_chambers_joined_topics', _joinedTopicIds);
      
      // Save topics
      final topicsJson = jsonEncode(_topics.map((topic) => topic.toJson()).toList());
      await prefs.setString('echo_chambers_topics', topicsJson);
      
    } catch (e) {
      print('Error saving Echo Chambers data: $e');
    }
  }
  
  // Merge joined status with loaded topics
  void _mergeJoinedStatus() {
    _topics = _topics.map((topic) {
      final isJoined = _joinedTopicIds.contains(topic.id);
      if (topic.isJoined != isJoined) {
        return topic.copyWith(isJoined: isJoined);
      }
      return topic;
    }).toList();
  }
  
  // Fetch all topics (currently using mock data)
  Future<void> fetchTopics() async {
    print('EchoChambersProvider - Fetching topics');
    _isLoading = true;
    _hasError = false;
    notifyListeners();
    
    try {
      // Ensure there's at least a small delay to show loading state
      await Future.delayed(const Duration(milliseconds: 500));
      
      // Call the service to get topics
      final topics = await _echoChambersService.getTopics();
      
      if (topics.isEmpty) {
        print('EchoChambersProvider - No topics returned from service, using fallback mock data');
        // Fallback to directly using mock data if the service returns empty
        _topics = DiscussionTopic.getMockTopics();
      } else {
        // If successful, update the state
        _topics = topics;
      }
      
      // Merge joined status with loaded topics
      _mergeJoinedStatus();
      
      // Save to cache
      await _saveCachedData();
      
      print('EchoChambersProvider - Fetched ${_topics.length} topics');
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      print('EchoChambersProvider - Error fetching topics: $e');
      // Try to use mock data on error
      try {
        _topics = DiscussionTopic.getMockTopics();
        _mergeJoinedStatus();
        print('EchoChambersProvider - Fallback to mock data successful: ${_topics.length} topics');
        _isLoading = false;
        notifyListeners();
      } catch (fallbackError) {
        _isLoading = false;
        _hasError = true;
        _errorMessage = 'Failed to load topics: $e';
        print('EchoChambersProvider - Error with fallback: $_errorMessage');
        notifyListeners();
      }
    }
  }
  
  // Fetch topic details by ID
  Future<DiscussionTopic?> fetchTopicDetails(String topicId) async {
    try {
      // Check if we already have cached details
      if (_topicDetailsCache.containsKey(topicId)) {
        return _topicDetailsCache[topicId];
      }
      
      // Find the topic in our list
      final topic = _topics.firstWhere(
        (t) => t.id == topicId,
        orElse: () => throw Exception('Topic not found'),
      );
      
      // Simulate network delay
      await Future.delayed(const Duration(milliseconds: 800));
      
      // In a real app, you would make an API call here to get detailed topic data
      // For now, we'll enhance our mock topic with additional data
      final posts = await fetchPostsForTopic(topicId);
      final moderators = User.getMockUsers().take(2).toList();
      
      final detailedTopic = topic.copyWith(
        recentPosts: posts.take(3).toList(),
        moderators: moderators,
      );
      
      // Cache the detailed topic
      _topicDetailsCache[topicId] = detailedTopic;
      
      return detailedTopic;
    } catch (e) {
      print('Error fetching topic details: $e');
      return null;
    }
  }
  
  // Fetch posts for a topic
  Future<List<Post>> fetchPostsForTopic(String topicId) async {
    try {
      // Check if we already have cached posts
      if (_postsCache.containsKey(topicId)) {
        return _postsCache[topicId]!;
      }
      
      // Simulate network delay
      await Future.delayed(const Duration(milliseconds: 1200));
      
      // In a real app, you would make an API call here
      // For now, we'll use the mock data
      final posts = Post.getMockPostsForTopic(topicId);
      
      // Add random media attachments and reactions to some posts
      final enhancedPosts = posts.map((post) {
        if (post.id.hashCode % 3 == 0) { // Add media to every third post
          final attachments = [MediaAttachment.getMockAttachments()[post.id.hashCode % 5]];
          final reactions = Reaction.getMockReactions(post.id);
          return post.copyWith(
            mediaAttachments: attachments,
            reactions: reactions,
          );
        }
        return post;
      }).toList();
      
      // Cache the posts
      _postsCache[topicId] = enhancedPosts;
      
      // Add to feed posts
      _feedPosts.addAll(enhancedPosts);
      
      return enhancedPosts;
    } catch (e) {
      print('Error fetching posts: $e');
      return [];
    }
  }
  
  // Join a topic
  Future<bool> joinTopic(String topicId) async {
    try {
      // In a real app, you would make an API call here
      // For now, we'll just update local state
      
      if (_joinedTopicIds.contains(topicId)) {
        return true; // Already joined
      }
      
      // Simulate network delay
      await Future.delayed(const Duration(milliseconds: 500));
      
      // Add to joined topics
      _joinedTopicIds.add(topicId);
      
      // Update the topic in our list
      final topicIndex = _topics.indexWhere((t) => t.id == topicId);
      if (topicIndex >= 0) {
        _topics[topicIndex] = _topics[topicIndex].copyWith(isJoined: true);
      }
      
      // Update the topic in our detail cache if present
      if (_topicDetailsCache.containsKey(topicId)) {
        _topicDetailsCache[topicId] = _topicDetailsCache[topicId]!.copyWith(isJoined: true);
      }
      
      // Save to cache
      await _saveCachedData();
      
      notifyListeners();
      return true;
    } catch (e) {
      print('Error joining topic: $e');
      return false;
    }
  }
  
  // Leave a topic
  Future<bool> leaveTopic(String topicId) async {
    try {
      // In a real app, you would make an API call here
      // For now, we'll just update local state
      
      if (!_joinedTopicIds.contains(topicId)) {
        return true; // Not joined yet
      }
      
      // Simulate network delay
      await Future.delayed(const Duration(milliseconds: 500));
      
      // Remove from joined topics
      _joinedTopicIds.remove(topicId);
      
      // Update the topic in our list
      final topicIndex = _topics.indexWhere((t) => t.id == topicId);
      if (topicIndex >= 0) {
        _topics[topicIndex] = _topics[topicIndex].copyWith(isJoined: false);
      }
      
      // Update the topic in our detail cache if present
      if (_topicDetailsCache.containsKey(topicId)) {
        _topicDetailsCache[topicId] = _topicDetailsCache[topicId]!.copyWith(isJoined: false);
      }
      
      // Save to cache
      await _saveCachedData();
      
      notifyListeners();
      return true;
    } catch (e) {
      print('Error leaving topic: $e');
      return false;
    }
  }
  
  // Add a post to a topic
  Future<Post?> addPost(String topicId, String content, {List<MediaAttachment>? mediaAttachments}) async {
    try {
      // In a real app, you would make an API call here
      // For now, we'll just update local state
      
      // Simulate network delay
      await Future.delayed(const Duration(milliseconds: 800));
      
      // Create a mock user for the current user
      final currentUser = User.getMockUsers()[0]; // Using the first mock user as the current user
      
      // Create a new post
      final newPost = Post(
        id: 'local_${DateTime.now().millisecondsSinceEpoch}',
        content: content,
        author: currentUser,
        createdAt: DateTime.now(),
        mediaAttachments: mediaAttachments,
        topicId: topicId,
      );
      
      // Add to posts cache
      if (_postsCache.containsKey(topicId)) {
        _postsCache[topicId] = [newPost, ..._postsCache[topicId]!];
      } else {
        _postsCache[topicId] = [newPost];
      }
      
      // Add to feed posts
      _feedPosts.insert(0, newPost);
      
      // Update topic post count
      final topicIndex = _topics.indexWhere((t) => t.id == topicId);
      if (topicIndex >= 0) {
        _topics[topicIndex] = _topics[topicIndex].copyWith(
          postsCount: _topics[topicIndex].postsCount + 1,
        );
      }
      
      // Update topic in detail cache if present
      if (_topicDetailsCache.containsKey(topicId)) {
        final List<Post> recentPostsList = [newPost];
        if (_topicDetailsCache[topicId]!.recentPosts != null) {
          recentPostsList.addAll(_topicDetailsCache[topicId]!.recentPosts!);
        }
        
        _topicDetailsCache[topicId] = _topicDetailsCache[topicId]!.copyWith(
          postsCount: _topicDetailsCache[topicId]!.postsCount + 1,
          recentPosts: recentPostsList.take(3).toList(),
        );
      }
      
      notifyListeners();
      return newPost;
    } catch (e) {
      print('Error adding post: $e');
      return null;
    }
  }
  
  // Search topics
  List<DiscussionTopic> searchTopics(String query) {
    if (query.isEmpty) return _topics;
    
    final searchTerms = query.toLowerCase().split(' ');
    
    return _topics.where((topic) {
      // Check if topic title, description, or tags match any search term
      return searchTerms.any((term) => 
        topic.title.toLowerCase().contains(term) || 
        topic.description.toLowerCase().contains(term) ||
        topic.tags.any((tag) => tag.toLowerCase().contains(term))
      );
    }).toList();
  }
  
  // Clear local cache (useful for debugging or user logout)
  Future<void> clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('echo_chambers_joined_topics');
      await prefs.remove('echo_chambers_topics');
      
      _topics = [];
      _postsCache = {};
      _topicDetailsCache = {};
      _joinedTopicIds = [];
      _feedPosts = [];
      
      _isInitialized = false;
      
      notifyListeners();
    } catch (e) {
      print('Error clearing cache: $e');
    }
  }
  
  // Refresh posts for a topic
  Future<void> refreshPostsForTopic(String topicId) async {
    try {
      // Remove from cache to force refresh
      _postsCache.remove(topicId);
      
      // Fetch fresh posts
      final freshPosts = await fetchPostsForTopic(topicId);
      
      // Update topic details cache if it exists
      if (_topicDetailsCache.containsKey(topicId)) {
        // Create a copy of recent posts
        final recentPostsList = freshPosts.take(3).toList();
        
        // Update topic details with fresh recent posts
        _topicDetailsCache[topicId] = _topicDetailsCache[topicId]!.copyWith(
          recentPosts: recentPostsList,
        );
      }
      
      notifyListeners();
    } catch (e) {
      print('Error refreshing posts: $e');
    }
  }

  /// Like a post
  Future<void> likePost(String postId) async {
    try {
      final result = await _echoChambersService.likePost("", postId);
      if (result) {
        _updatePostAfterReaction(postId, ReactionType.like, true);
      }
    } catch (e) {
      _setError('Failed to like post: ${e.toString()}');
    }
  }

  /// Unlike a post
  Future<void> unlikePost(String postId) async {
    try {
      final result = await _echoChambersService.unlikePost("", postId);
      if (result) {
        _updatePostAfterReaction(postId, ReactionType.like, false);
      }
    } catch (e) {
      _setError('Failed to unlike post: ${e.toString()}');
    }
  }
  
  /// Dislike a post
  Future<void> dislikePost(String postId) async {
    try {
      final result = await _echoChambersService.dislikePost("", postId);
      if (result) {
        _updatePostAfterReaction(postId, ReactionType.dislike, true);
      }
    } catch (e) {
      _setError('Failed to dislike post: ${e.toString()}');
    }
  }
  
  /// Remove dislike from a post
  Future<void> undislikePost(String postId) async {
    try {
      final result = await _echoChambersService.undislikePost("", postId);
      if (result) {
        _updatePostAfterReaction(postId, ReactionType.dislike, false);
      }
    } catch (e) {
      _setError('Failed to remove dislike: ${e.toString()}');
    }
  }
  
  /// Update a post after a reaction (like, dislike) has been added or removed
  void _updatePostAfterReaction(String postId, ReactionType reactionType, bool isAdding) {
    // Get current user
    final currentUser = User.getMockUsers()[0]; // Using the first mock user as the current user
    
    // First, update any post in the feedPosts list
    final feedPostIndex = _feedPosts.indexWhere((post) => post.id == postId);
    if (feedPostIndex != -1) {
      final updatedPost = _updatePostReaction(_feedPosts[feedPostIndex], reactionType, isAdding, currentUser);
      _feedPosts[feedPostIndex] = updatedPost;
    }
    
    // Then update any post in the topicDetailsCache
    for (final topicId in _topicDetailsCache.keys) {
      final topicCache = _topicDetailsCache[topicId]!;
      
      // Update in recent posts
      if (topicCache.recentPosts != null) {
        final recentPostIndex = topicCache.recentPosts!.indexWhere((post) => post.id == postId);
        if (recentPostIndex != -1) {
          final updatedPost = _updatePostReaction(topicCache.recentPosts![recentPostIndex], reactionType, isAdding, currentUser);
          topicCache.recentPosts![recentPostIndex] = updatedPost;
        }
      }
    }
    
    // Update posts in the postsCache
    for (final topicId in _postsCache.keys) {
      final posts = _postsCache[topicId]!;
      final postIndex = posts.indexWhere((post) => post.id == postId);
      if (postIndex != -1) {
        final updatedPost = _updatePostReaction(posts[postIndex], reactionType, isAdding, currentUser);
        posts[postIndex] = updatedPost;
      }
    }
    
    // Update the UI
    notifyListeners();
  }
  
  /// Update a single post with the new reaction
  Post _updatePostReaction(Post post, ReactionType reactionType, bool isAdding, User currentUser) {
    // Create a copy of the existing reactions or initialize an empty list
    final reactions = post.reactions?.toList() ?? [];
    
    if (isAdding) {
      // Add the reaction if it doesn't exist
      if (!reactions.any((r) => r.user.id == currentUser.id && r.type == reactionType)) {
        reactions.add(Reaction(
          id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
          type: reactionType,
          user: currentUser,
          createdAt: DateTime.now(),
        ));
      }
    } else {
      // Remove the reaction if it exists
      reactions.removeWhere((r) => r.user.id == currentUser.id && r.type == reactionType);
    }
    
    // Update the counts based on reaction type
    int likesCount = post.likesCount;
    int dislikesCount = post.dislikesCount;
    
    if (reactionType == ReactionType.like) {
      likesCount = isAdding ? likesCount + 1 : likesCount - 1;
    } else if (reactionType == ReactionType.dislike) {
      dislikesCount = isAdding ? dislikesCount + 1 : dislikesCount - 1;
    }
    
    // Create an updated post with the new reactions and counts
    return post.copyWith(
      reactions: reactions,
      likesCount: likesCount,
      dislikesCount: dislikesCount,
    );
  }
} 