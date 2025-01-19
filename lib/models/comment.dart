import 'package:pov/models/user.dart';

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
  final List<Comment> replies;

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
    this.replies = const [],
  });

  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      pk: json['pk'],
      user: User.fromJson(json['user']),
      vision: json['vision'],
      text: json['text'],
      createdAt: DateTime.parse(json['created_at']),
      likesCount: json['likesCount'] ?? 0,
      isLiked: json['isLikedByUser'] ?? false,
      parentComment: json['initial_comment'] != null 
          ? Comment.fromJson(json['initial_comment'])
          : null,
      isReply: json['is_reply'] ?? false,
      replies: (json['replies'] as List<dynamic>?)
          ?.map((reply) => Comment.fromJson(reply))
          .toList() ?? [],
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
      'replies': replies.map((reply) => reply.toJson()).toList(),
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
    List<Comment>? replies,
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
      replies: replies ?? this.replies,
    );
  }
}
