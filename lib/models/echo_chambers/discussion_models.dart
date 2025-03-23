import 'package:flutter/material.dart';

class DiscussionTopic {
  final String id;
  final String title;
  final String description;
  final String imageUrl;
  final int postCount;
  final int participantCount;
  final bool isOfficial;
  final DateTime createdAt;
  final String createdBy;
  final List<String> tags;
  final List<Color> backgroundGradient;

  DiscussionTopic({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.postCount,
    required this.participantCount,
    this.isOfficial = false,
    required this.createdAt,
    required this.createdBy,
    this.tags = const [],
    required this.backgroundGradient,
  });

  factory DiscussionTopic.fromJson(Map<String, dynamic> json) {
    // Parse createdAt
    final createdAt = json['createdAt'] != null
        ? DateTime.tryParse(json['createdAt']) ?? DateTime.now()
        : DateTime.now();
    
    // Parse tags
    final List<String> tags = [];
    if (json['tags'] != null) {
      for (var tag in json['tags']) {
        tags.add(tag.toString());
      }
    }
    
    // Parse or generate background gradient
    List<Color> backgroundGradient;
    if (json['backgroundGradient'] != null && json['backgroundGradient'] is List) {
      backgroundGradient = (json['backgroundGradient'] as List)
          .map((color) => Color(int.parse(color.toString())))
          .toList();
    } else {
      // Default gradient colors if none provided
      backgroundGradient = [
        Colors.blue.shade900,
        Colors.blue.shade600,
      ];
    }
    
    return DiscussionTopic(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
      postCount: json['postCount'] ?? 0,
      participantCount: json['participantCount'] ?? 0,
      isOfficial: json['isOfficial'] ?? false,
      createdAt: createdAt,
      createdBy: json['createdBy'] ?? '',
      tags: tags,
      backgroundGradient: backgroundGradient,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'imageUrl': imageUrl,
      'postCount': postCount,
      'participantCount': participantCount,
      'isOfficial': isOfficial,
      'createdAt': createdAt.toIso8601String(),
      'createdBy': createdBy,
      'tags': tags,
      'backgroundGradient': backgroundGradient.map((color) => color.value).toList(),
    };
  }
}

class Post {
  final String id;
  final String topicId;
  final String authorId;
  final String authorName;
  final String? authorProfilePic;
  final String content;
  final int likeCount;
  final int commentCount;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool isAuthor;
  final bool liked;

  Post({
    required this.id,
    required this.topicId,
    required this.authorId,
    required this.authorName,
    this.authorProfilePic,
    required this.content,
    this.likeCount = 0,
    this.commentCount = 0,
    required this.createdAt,
    this.updatedAt,
    this.isAuthor = false,
    this.liked = false,
  });

  factory Post.fromJson(Map<String, dynamic> json, {required String currentUserId}) {
    // Parse dates
    final createdAt = json['createdAt'] != null
        ? DateTime.tryParse(json['createdAt']) ?? DateTime.now()
        : DateTime.now();
    
    final updatedAt = json['updatedAt'] != null
        ? DateTime.tryParse(json['updatedAt'])
        : null;
    
    // Check if the current user is the author
    final isAuthor = json['authorId'] == currentUserId;
    
    // Check if the current user has liked this post
    bool liked = false;
    if (json['likedBy'] != null && json['likedBy'] is List) {
      liked = (json['likedBy'] as List).contains(currentUserId);
    }
    
    return Post(
      id: json['id'] ?? '',
      topicId: json['topicId'] ?? '',
      authorId: json['authorId'] ?? '',
      authorName: json['authorName'] ?? 'Anonymous',
      authorProfilePic: json['authorProfilePic'],
      content: json['content'] ?? '',
      likeCount: json['likeCount'] ?? 0,
      commentCount: json['commentCount'] ?? 0,
      createdAt: createdAt,
      updatedAt: updatedAt,
      isAuthor: isAuthor,
      liked: liked,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'topicId': topicId,
      'authorId': authorId,
      'authorName': authorName,
      'authorProfilePic': authorProfilePic,
      'content': content,
      'likeCount': likeCount,
      'commentCount': commentCount,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  Post copyWith({
    String? id,
    String? topicId,
    String? authorId,
    String? authorName,
    String? authorProfilePic,
    String? content,
    int? likeCount,
    int? commentCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isAuthor,
    bool? liked,
  }) {
    return Post(
      id: id ?? this.id,
      topicId: topicId ?? this.topicId,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      authorProfilePic: authorProfilePic ?? this.authorProfilePic,
      content: content ?? this.content,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isAuthor: isAuthor ?? this.isAuthor,
      liked: liked ?? this.liked,
    );
  }
}

class Comment {
  final String id;
  final String postId;
  final String authorId;
  final String authorName;
  final String? authorProfilePic;
  final String content;
  final int likeCount;
  final DateTime createdAt;
  final bool isAuthor;
  final bool liked;

  Comment({
    required this.id,
    required this.postId,
    required this.authorId,
    required this.authorName,
    this.authorProfilePic,
    required this.content,
    this.likeCount = 0,
    required this.createdAt,
    this.isAuthor = false,
    this.liked = false,
  });

  factory Comment.fromJson(Map<String, dynamic> json, {required String currentUserId}) {
    // Parse date
    final createdAt = json['createdAt'] != null
        ? DateTime.tryParse(json['createdAt']) ?? DateTime.now()
        : DateTime.now();
    
    // Check if the current user is the author
    final isAuthor = json['authorId'] == currentUserId;
    
    // Check if the current user has liked this comment
    bool liked = false;
    if (json['likedBy'] != null && json['likedBy'] is List) {
      liked = (json['likedBy'] as List).contains(currentUserId);
    }
    
    return Comment(
      id: json['id'] ?? '',
      postId: json['postId'] ?? '',
      authorId: json['authorId'] ?? '',
      authorName: json['authorName'] ?? 'Anonymous',
      authorProfilePic: json['authorProfilePic'],
      content: json['content'] ?? '',
      likeCount: json['likeCount'] ?? 0,
      createdAt: createdAt,
      isAuthor: isAuthor,
      liked: liked,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'postId': postId,
      'authorId': authorId,
      'authorName': authorName,
      'authorProfilePic': authorProfilePic,
      'content': content,
      'likeCount': likeCount,
      'createdAt': createdAt.toIso8601String(),
    };
  }
} 