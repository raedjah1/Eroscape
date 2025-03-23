import 'package:flutter/material.dart';
import 'package:pov/services/api/comment_service.dart';
import 'package:pov/models/comment.dart';
import 'package:pov/models/spectator.dart';

class CommentProvider with ChangeNotifier {
  final CommentService commentService;
  List<Comment> comments = [];
  bool loadingComments = true;
  bool loadingMoreComments = false;
  String? nextPageUrl;
  int totalComments = 0;
  bool errorLoadingComments = false;
  Map<int, List<Comment>> replies = {};
  bool loadingReplies = false;
  bool errorLoadingReplies = false;
  int beingLoaded = -1;
  
  // For paginated replies
  Map<int, List<Comment>> paginatedReplies = {};
  Map<int, bool> loadingPaginatedReplies = {};
  Map<int, bool> loadingMorePaginatedReplies = {};
  Map<int, String?> nextPageUrlReplies = {};
  Map<int, int> totalReplies = {};
  Map<int, bool> errorLoadingPaginatedReplies = {};

  CommentProvider(this.commentService);

  Future<void> getComments(int visionId) async {
    loadingComments = true;
    notifyListeners();
    
    final response = await commentService.getComments(visionId);
    loadingComments = false;
    
    if (!response.containsKey('error')) {
      comments = ((response['data'] ?? []) as List)
          .map((comment) => Comment.fromJson(comment))
          .toList();
      nextPageUrl = response['next'];
      totalComments = response['count'] ?? 0;
      
      for (var comment in comments) {
        replies[comment.pk!] = [];
      }
    } else {
      errorLoadingComments = true;
    }
    notifyListeners();
  }

  Future<void> loadMoreComments(int visionId) async {
    if (nextPageUrl == null || loadingMoreComments) return;

    loadingMoreComments = true;
    notifyListeners();

    final response = await commentService.getComments(visionId, nextPageUrl: nextPageUrl);
    loadingMoreComments = false;

    if (!response.containsKey('error')) {
      final newComments = ((response['data'] ?? []) as List)
          .map((comment) => Comment.fromJson(comment))
          .toList();
      
      comments.addAll(newComments);
      nextPageUrl = response['next'];
      totalComments = response['count'] ?? totalComments;

      for (var comment in newComments) {
        replies[comment.pk!] = [];
      }
    }
    notifyListeners();
  }

  Future<void> getReplies(int commentId) async {
    loadingReplies = true;
    notifyListeners();

    final response = await commentService.getReplies(commentId);
    loadingReplies = false;
    
    if (!response.containsKey('error')) {
      replies[commentId] = ((response['data'] ?? []) as List)
          .map((reply) => Comment.fromJson(reply))
          .toList();
    } else {
      errorLoadingReplies = true;
    }
    notifyListeners();
  }

  Future<void> postComment(int visionId, String text) async {
    final response = await commentService.postComment(visionId, text);
    if (!response.containsKey('error')) {
      Comment newComment = Comment.fromJson(response);
      comments.insert(0, newComment);
      replies[newComment.pk!] = [];
      notifyListeners();
    }
  }

  Future<bool> postReply(int parentCommentId, String text) async {
    try {
      final response = await commentService.postReply(parentCommentId, text);
      if (response != null) {
        final newReply = Comment.fromJson(response);
        
        // Add to regular replies map
        if (replies.containsKey(parentCommentId)) {
          replies[parentCommentId]!.insert(0, newReply);
        } else {
          replies[parentCommentId] = [newReply];
        }
        
        // Also add to paginated replies map for the comment replies modal
        if (paginatedReplies.containsKey(parentCommentId)) {
          paginatedReplies[parentCommentId]!.insert(0, newReply);
        }
        
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      print('Error posting reply: $e');
      return false;
    }
  }

  Future<void> likeOrDislikeComment(Comment comment) async {
    // Store the old state in case we need to revert
    final oldLikesCount = comment.likesCount;
    final wasLiked = comment.isLiked;
    
    // Optimistically update the UI
    comment.isLiked = !comment.isLiked;
    comment.likesCount += comment.isLiked ? 1 : -1;
    notifyListeners();

    try {
      final response = comment.isLiked 
          ? await commentService.likeComment(comment.pk!)
          : await commentService.unlikeComment(comment.pk!);

      if (response.containsKey('error')) {
        // Revert changes if the request failed
        comment.isLiked = wasLiked;
        comment.likesCount = oldLikesCount;
        notifyListeners();
      }
    } catch (e) {
      // Revert changes on error
      comment.isLiked = wasLiked;
      comment.likesCount = oldLikesCount;
      notifyListeners();
    }
  }

  Future<void> deleteComment(Comment comment) async {
    int commentId = comment.pk!;
    int index = comments.indexOf(comment);

    comments.remove(comment);
    notifyListeners();
    final response = await commentService.deleteComment(commentId);
    if (response.containsKey('error')) {
      comments.insert(index, comment);
      notifyListeners();
    }
  }

  Future<bool> editComment(Comment comment, String newText) async {
    // Store the old text in case we need to revert
    final oldText = comment.text;
    final commentIndex = comments.indexOf(comment);
    
    // Create a new comment with updated text
    final updatedComment = comment.copyWith(text: newText);
    
    // Replace the old comment with the updated one
    if (commentIndex != -1) {
      comments[commentIndex] = updatedComment;
    }
    
    // Also update in replies if it exists there
    for (var commentId in replies.keys) {
      final replyIndex = replies[commentId]?.indexOf(comment) ?? -1;
      if (replyIndex != -1) {
        replies[commentId]![replyIndex] = updatedComment;
      }
    }
    
    // Also update in paginated replies if it exists there
    for (var commentId in paginatedReplies.keys) {
      final replyIndex = paginatedReplies[commentId]?.indexOf(comment) ?? -1;
      if (replyIndex != -1) {
        paginatedReplies[commentId]![replyIndex] = updatedComment;
      }
    }
    
    notifyListeners();

    try {
      final response = await commentService.editComment(comment.pk!, newText);
      
      if (response.containsKey('error')) {
        // Revert changes if the request failed
        if (commentIndex != -1) {
          comments[commentIndex] = comment;
        }
        
        // Revert in replies if it exists there
        for (var commentId in replies.keys) {
          final replyIndex = replies[commentId]?.indexOf(updatedComment) ?? -1;
          if (replyIndex != -1) {
            replies[commentId]![replyIndex] = comment;
          }
        }
        
        // Revert in paginated replies if it exists there
        for (var commentId in paginatedReplies.keys) {
          final replyIndex = paginatedReplies[commentId]?.indexOf(updatedComment) ?? -1;
          if (replyIndex != -1) {
            paginatedReplies[commentId]![replyIndex] = comment;
          }
        }
        
        notifyListeners();
        return false;
      }
      return true;
    } catch (e) {
      // Revert changes on error
      if (commentIndex != -1) {
        comments[commentIndex] = comment;
      }
      
      // Revert in replies if it exists there
      for (var commentId in replies.keys) {
        final replyIndex = replies[commentId]?.indexOf(updatedComment) ?? -1;
        if (replyIndex != -1) {
          replies[commentId]![replyIndex] = comment;
        }
      }
      
      // Revert in paginated replies if it exists there
      for (var commentId in paginatedReplies.keys) {
        final replyIndex = paginatedReplies[commentId]?.indexOf(updatedComment) ?? -1;
        if (replyIndex != -1) {
          paginatedReplies[commentId]![replyIndex] = comment;
        }
      }
      
      notifyListeners();
      return false;
    }
  }

  Future<void> getRepliesPaginated(int commentId) async {
    loadingPaginatedReplies[commentId] = true;
    notifyListeners();
    
    final response = await commentService.getCommentRepliesPaginated(commentId);
    loadingPaginatedReplies[commentId] = false;
    
    if (!response.containsKey('error')) {
      paginatedReplies[commentId] = ((response['data'] ?? []) as List)
          .map((reply) => Comment.fromJson(reply))
          .toList();
      nextPageUrlReplies[commentId] = response['next'];
      totalReplies[commentId] = response['count'] ?? 0;
    } else {
      errorLoadingPaginatedReplies[commentId] = true;
    }
    notifyListeners();
  }

  Future<void> loadMoreRepliesPaginated(int commentId) async {
    if (nextPageUrlReplies[commentId] == null || loadingMorePaginatedReplies[commentId] == true) return;

    loadingMorePaginatedReplies[commentId] = true;
    notifyListeners();

    final response = await commentService.getCommentRepliesPaginated(commentId, nextPageUrl: nextPageUrlReplies[commentId]);
    loadingMorePaginatedReplies[commentId] = false;

    if (!response.containsKey('error')) {
      final newReplies = ((response['data'] ?? []) as List)
          .map((reply) => Comment.fromJson(reply))
          .toList();
      
      if (paginatedReplies[commentId] != null) {
        paginatedReplies[commentId]!.addAll(newReplies);
      } else {
        paginatedReplies[commentId] = newReplies;
      }
      
      nextPageUrlReplies[commentId] = response['next'];
      totalReplies[commentId] = response['count'] ?? totalReplies[commentId] ?? 0;
    }
    notifyListeners();
  }
}
