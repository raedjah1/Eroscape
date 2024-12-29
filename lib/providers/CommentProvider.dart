import 'package:flutter/material.dart';
import 'package:pov/services/api/comment_service.dart';
import 'package:pov/models/comment.dart';
import 'package:pov/models/spectator.dart'; // Ensure this is imported

class CommentProvider with ChangeNotifier {
  final CommentService commentService;
  List<Comment> comments = [];
  bool loadingComments = true;
  int beingLoaded = -1;
  bool errorLoadingComments = false;
  Map<int, List<Comment>> replies =
      {}; // A map from comment id to list of replies
  bool loadingReplies = false;
  bool errorLoadingReplies = false;
  Map<int, int> replyLength = {};

  CommentProvider(this.commentService);

  addCommentToCommentsList(Comment comment) {
    comments.add(comment);
    replies[comment.pk!] = [];
    notifyListeners();
  }

  getComments(int visionId) async {
    final response = await commentService.getComments(visionId);
    loadingComments = false;
    if (!response.containsKey('error')) {
      comments = ((response['data'] ?? []) as List)
          .map((comment) => Comment.fromJson(comment))
          .toList();
      for (var comment in comments) {
        replies[comment.pk!] = [];
      }
      notifyListeners();
    } else {
      errorLoadingComments = true;
      notifyListeners();
    }
  }

  deleteComment(Comment comment) async {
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

  Future<void> likeOrDislikeComment(Comment comment) async {
    int oldLikes = comment.likesCount;
    Spectator? spectator = commentService.apiService.spectator;

    if (spectator == null) {
      return; // Handle the case where spectator is null
    }

    List<Object> likedComments = spectator.likedComments ?? [];

    bool liked = likedComments.contains(comment.pk!);

    if (liked) {
      comment.likesCount -= 1;
      likedComments.remove(comment.pk!);
    } else {
      comment.likesCount += 1;
      likedComments.add(comment.pk!);
    }
    notifyListeners();

    final response = liked ? await commentService.unlikeComment(comment.pk!) : await commentService.likeComment(comment.pk!);
    if (response.containsKey('error')) {
      comment.likesCount = oldLikes;
      if (liked) {
        likedComments.add(comment.pk!);
      } else {
        likedComments.remove(comment.pk!);
      }
      notifyListeners();
    }
  }
}
