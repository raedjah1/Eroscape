import 'package:pov/models/user.dart';
import 'dart:convert';

class Comment {
  final int? pk;
  final User user;
  final int vision;
  final String text;
  final DateTime createdAt;
  int likesCount;
  bool isLiked;
  final Comment? parentComment;
  final bool isReply;
  int repliesCount;

  Comment({
    this.pk,
    required this.user,
    required this.vision,
    required this.text,
    required this.createdAt,
    this.likesCount = 0,
    this.isLiked = false,
    this.parentComment,
    this.isReply = false,
    this.repliesCount = 0,
  });

  factory Comment.fromJson(Map<String, dynamic> json) {
    // Ensure text is properly decoded from UTF-8 if needed
    String text = '';
    if (json['text'] != null) {
      if (json['text'] is String) {
        text = json['text'];
      } else {
        try {
          // Try to handle cases where text might be encoded differently
          text = utf8.decode(utf8.encode(json['text'].toString()));
        } catch (e) {
          text = json['text'].toString();
        }
      }
    }
    
    return Comment(
      pk: json['pk'],
      user: User.fromJson(json['user']),
      vision: json['vision'],
      text: text,
      createdAt: DateTime.parse(json['created_at']),
      likesCount: json['likesCount'] ?? 0,
      isLiked: json['isLikedByUser'] ?? false,
      parentComment: json['initial_comment'] != null 
          ? Comment.fromJson(json['initial_comment'])
          : null,
      isReply: json['is_reply'] ?? false,
      repliesCount: json['replies_count'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pk': pk,
      'user': user.toJson(),
      'vision': vision,
      'text': text,
      'created_at': createdAt.toIso8601String(),
      'likesCount': likesCount,
      'isLikedByUser': isLiked,
      'initial_comment': parentComment?.toJson(),
      'is_reply': isReply,
      'replies_count': repliesCount,
    };
  }

  Comment copyWith({
    int? pk,
    User? user,
    int? vision,
    String? text,
    DateTime? createdAt,
    int? likesCount,
    bool? isLiked,
    Comment? parentComment,
    bool? isReply,
    int? repliesCount,
  }) {
    return Comment(
      pk: pk ?? this.pk,
      user: user ?? this.user,
      vision: vision ?? this.vision,
      text: text ?? this.text,
      createdAt: createdAt ?? this.createdAt,
      likesCount: likesCount ?? this.likesCount,
      isLiked: isLiked ?? this.isLiked,
      parentComment: parentComment ?? this.parentComment,
      isReply: isReply ?? this.isReply,
      repliesCount: repliesCount ?? this.repliesCount,
    );
  }
}
