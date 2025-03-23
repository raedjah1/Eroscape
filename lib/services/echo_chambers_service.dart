import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:pov/models/echo_chambers/discussion_topic.dart';
import 'package:pov/models/echo_chambers/post.dart';
import 'package:pov/models/echo_chambers/user.dart';
import 'package:pov/models/echo_chambers/media_attachment.dart';
import 'package:pov/services/api/api_integration_service.dart';

/// Service class to handle Echo Chambers API operations
/// This acts as an abstraction layer between the provider and the API
class EchoChambersService {
  final APIIntegrationService _apiService;
  
  // Base API endpoint for Echo Chambers
  static const String _baseEndpoint = '/echo-chambers';
  
  EchoChambersService(this._apiService);
  
  // Get all topics
  Future<List<DiscussionTopic>> getTopics() async {
    try {
      print('EchoChambersService - Getting topics');
      
      // When API is ready, uncomment the following code:
      /*
      final response = await _apiService.get('$_baseEndpoint/topics');
      
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((json) => DiscussionTopic.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load topics: ${response.reasonPhrase}');
      }
      */
      
      // For now, return mock data with a delay to simulate network request
      await Future.delayed(const Duration(milliseconds: 1500));
      final topics = DiscussionTopic.getMockTopics();
      print('EchoChambersService - Retrieved ${topics.length} topics');
      return topics;
    } catch (e) {
      // Log the error (in a real app, send to error reporting service)
      print('Error fetching topics: $e');
      return []; // Return empty list on error
    }
  }
  
  // Get detailed topic by ID
  Future<DiscussionTopic?> getTopicDetails(String topicId) async {
    try {
      print('EchoChambersService - Getting topic details for ID: $topicId');
      
      // When API is ready, uncomment the following code:
      /*
      final response = await _apiService.get('$_baseEndpoint/topics/$topicId');
      
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        return DiscussionTopic.fromJson(json);
      } else if (response.statusCode == 404) {
        return null; // Topic not found
      } else {
        throw Exception('Failed to load topic details: ${response.reasonPhrase}');
      }
      */
      
      // For now, return enhanced mock data with a delay
      await Future.delayed(const Duration(milliseconds: 800));
      
      try {
        final topic = DiscussionTopic.getMockTopics()
            .firstWhere((t) => t.id == topicId, orElse: () => throw Exception('Topic not found'));
        
        // Add mock posts and moderators
        final posts = Post.getMockPostsForTopic(topicId);
        final moderators = User.getMockUsers().take(2).toList();
        
        final result = topic.copyWith(
          recentPosts: posts.take(3).toList(),
          moderators: moderators,
        );
        
        print('EchoChambersService - Topic details retrieved for ID: $topicId');
        return result;
      } catch (e) {
        print('EchoChambersService - Topic not found with ID: $topicId');
        return null;
      }
    } catch (e) {
      // Log the error
      print('Error fetching topic details: $e');
      return null;
    }
  }
  
  // Get posts for a topic
  Future<List<Post>> getPostsForTopic(String topicId, {int page = 1, int limit = 20}) async {
    try {
      // When API is ready, uncomment the following code:
      /*
      final response = await _apiService.get(
        '$_baseEndpoint/topics/$topicId/posts?page=$page&limit=$limit'
      );
      
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((json) => Post.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load posts: ${response.reasonPhrase}');
      }
      */
      
      // For now, return mock data
      final posts = Post.getMockPostsForTopic(topicId);
      
      // Add random media attachments and reactions to some posts
      return posts.map((post) {
        if (post.id.hashCode % 3 == 0) { // Add media to every third post
          final attachments = [MediaAttachment.getMockAttachments()[post.id.hashCode % 5]];
          return post.copyWith(mediaAttachments: attachments);
        }
        return post;
      }).toList();
    } catch (e) {
      // Log the error
      print('Error fetching posts: $e');
      return []; // Return empty list on error
    }
  }
  
  // Join a topic
  Future<bool> joinTopic(String topicId) async {
    try {
      // When API is ready, uncomment the following code:
      /*
      final response = await _apiService.post(
        '$_baseEndpoint/topics/$topicId/join',
        body: {},
      );
      
      return response.statusCode == 200 || response.statusCode == 201;
      */
      
      // For now, simulate success
      await Future.delayed(const Duration(milliseconds: 500));
      return true;
    } catch (e) {
      // Log the error
      print('Error joining topic: $e');
      return false;
    }
  }
  
  // Leave a topic
  Future<bool> leaveTopic(String topicId) async {
    try {
      // When API is ready, uncomment the following code:
      /*
      final response = await _apiService.post(
        '$_baseEndpoint/topics/$topicId/leave',
        body: {},
      );
      
      return response.statusCode == 200;
      */
      
      // For now, simulate success
      await Future.delayed(const Duration(milliseconds: 500));
      return true;
    } catch (e) {
      // Log the error
      print('Error leaving topic: $e');
      return false;
    }
  }
  
  // Add a post to a topic
  Future<Post?> addPost(String topicId, String content, {List<MediaAttachment>? mediaAttachments}) async {
    try {
      // When API is ready, uncomment the following code:
      /*
      final Map<String, dynamic> body = {
        'content': content,
        'topicId': topicId,
      };
      
      if (mediaAttachments != null && mediaAttachments.isNotEmpty) {
        body['mediaAttachments'] = mediaAttachments.map((m) => m.toJson()).toList();
      }
      
      final response = await _apiService.post(
        '$_baseEndpoint/posts',
        body: body,
      );
      
      if (response.statusCode == 201) {
        final json = jsonDecode(response.body);
        return Post.fromJson(json);
      } else {
        throw Exception('Failed to create post: ${response.reasonPhrase}');
      }
      */
      
      // For now, simulate a successful post creation
      await Future.delayed(const Duration(milliseconds: 800));
      
      // Create a mock user for the current user
      final currentUser = User.getMockUsers()[0]; // Using the first mock user as the current user
      
      return Post(
        id: 'local_${DateTime.now().millisecondsSinceEpoch}',
        content: content,
        author: currentUser,
        createdAt: DateTime.now(),
        mediaAttachments: mediaAttachments,
        topicId: topicId,
      );
    } catch (e) {
      // Log the error
      print('Error creating post: $e');
      return null;
    }
  }
  
  // Search topics
  Future<List<DiscussionTopic>> searchTopics(String query) async {
    try {
      // When API is ready, uncomment the following code:
      /*
      final response = await _apiService.get(
        '$_baseEndpoint/topics/search?q=${Uri.encodeComponent(query)}'
      );
      
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((json) => DiscussionTopic.fromJson(json)).toList();
      } else {
        throw Exception('Failed to search topics: ${response.reasonPhrase}');
      }
      */
      
      // For now, search mock data
      final allTopics = DiscussionTopic.getMockTopics();
      
      if (query.isEmpty) {
        return allTopics;
      }
      
      final lowerQuery = query.toLowerCase();
      return allTopics.where((topic) {
        return topic.title.toLowerCase().contains(lowerQuery) || 
               topic.description.toLowerCase().contains(lowerQuery) ||
               topic.tags.any((tag) => tag.toLowerCase().contains(lowerQuery));
      }).toList();
    } catch (e) {
      // Log the error
      print('Error searching topics: $e');
      return []; // Return empty list on error
    }
  }
  
  // Get user's joined topics
  Future<List<String>> getJoinedTopics() async {
    try {
      // When API is ready, uncomment the following code:
      /*
      final response = await _apiService.get('$_baseEndpoint/user/topics');
      
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((json) => json['id'].toString()).toList();
      } else {
        throw Exception('Failed to get joined topics: ${response.reasonPhrase}');
      }
      */
      
      // For now, return mock data
      await Future.delayed(const Duration(milliseconds: 500));
      return ['2', '4', '5']; // Mock IDs of joined topics
    } catch (e) {
      // Log the error
      print('Error fetching joined topics: $e');
      return []; // Return empty list on error
    }
  }
  
  // Like a post
  Future<bool> likePost(String topicId, String postId) async {
    try {
      // When API is ready, uncomment the following code:
      /*
      final response = await _apiService.post(
        '$_baseEndpoint/posts/$postId/like',
        body: {},
      );
      
      return response.statusCode == 200;
      */
      
      // For now, simulate success
      await Future.delayed(const Duration(milliseconds: 500));
      return true;
    } catch (e) {
      // Log the error
      print('Error liking post: $e');
      return false;
    }
  }
  
  // Unlike a post
  Future<bool> unlikePost(String topicId, String postId) async {
    try {
      // When API is ready, uncomment the following code:
      /*
      final response = await _apiService.post(
        '$_baseEndpoint/posts/$postId/unlike',
        body: {},
      );
      
      return response.statusCode == 200;
      */
      
      // For now, simulate success
      await Future.delayed(const Duration(milliseconds: 500));
      return true;
    } catch (e) {
      // Log the error
      print('Error unliking post: $e');
      return false;
    }
  }
  
  // Update a post
  Future<bool> updatePost(String topicId, String postId, String newContent) async {
    try {
      // When API is ready, uncomment the following code:
      /*
      final response = await _apiService.put(
        '$_baseEndpoint/posts/$postId',
        body: {
          'content': newContent,
        },
      );
      
      return response.statusCode == 200;
      */
      
      // For now, simulate success
      await Future.delayed(const Duration(milliseconds: 700));
      return true;
    } catch (e) {
      // Log the error
      print('Error updating post: $e');
      return false;
    }
  }
  
  // Delete a post
  Future<bool> deletePost(String topicId, String postId) async {
    try {
      // When API is ready, uncomment the following code:
      /*
      final response = await _apiService.delete(
        '$_baseEndpoint/posts/$postId',
      );
      
      return response.statusCode == 200;
      */
      
      // For now, simulate success
      await Future.delayed(const Duration(milliseconds: 700));
      return true;
    } catch (e) {
      // Log the error
      print('Error deleting post: $e');
      return false;
    }
  }
  
  // Dislike a post
  Future<bool> dislikePost(String topicId, String postId) async {
    try {
      // When API is ready, uncomment the following code:
      /*
      final response = await _apiService.post(
        '$_baseEndpoint/posts/$postId/dislike',
        body: {},
      );
      
      return response.statusCode == 200;
      */
      
      // For now, simulate success
      await Future.delayed(const Duration(milliseconds: 500));
      return true;
    } catch (e) {
      // Log the error
      print('Error disliking post: $e');
      return false;
    }
  }
  
  // Remove dislike from a post
  Future<bool> undislikePost(String topicId, String postId) async {
    try {
      // When API is ready, uncomment the following code:
      /*
      final response = await _apiService.post(
        '$_baseEndpoint/posts/$postId/undislike',
        body: {},
      );
      
      return response.statusCode == 200;
      */
      
      // For now, simulate success
      await Future.delayed(const Duration(milliseconds: 500));
      return true;
    } catch (e) {
      // Log the error
      print('Error removing dislike from post: $e');
      return false;
    }
  }
} 