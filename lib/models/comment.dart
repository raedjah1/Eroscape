import 'package:pov/models/user.dart';

class Comment {
  int? pk;
  final String text;
  final int visionPk;
  final User user;
  int likesCount; // No longer final since it's mutable
  final DateTime createdAt;
  final Comment? initialComment;
  bool? uploaded;

  Comment({
    this.pk,
    required this.text,
    required this.visionPk,
    required this.user,
    required this.likesCount,
    required this.createdAt,
    this.initialComment,
    this.uploaded = true,
  });

  @override
  String toString() {
    return 'Comment(pk: $pk, text: $text)';
  }

  // Factory method for creating a Comment object from JSON with error handling
  factory Comment.fromJson(Map<String, dynamic> data) {
    return Comment(
      pk: data['pk'] as int?,
      text: data['text'] as String? ?? 'No text', // Default to 'No text' if missing
      visionPk: data['vision'] as int? ?? 0, // Default to 0 if missing
      user: User(
        pk: data['user']['pk'] as int? ?? 0,  
        username: data['user']['username'] as String? ?? 'Unknown user',
        token: '', // Assuming token is not provided here
        profilePicUrl: data['user']['profile_picture_url'] as String? ?? '',
        bio: '',
        signInMethod: '',
      ),
      likesCount: data['likes_count'] as int? ?? 0, // Default to 0 if missing
      createdAt: DateTime.tryParse(data['created_at'] as String? ?? '') ?? DateTime.now(),
      initialComment: data['initial_comment'] != null
          ? Comment.fromJson(data['initial_comment'] as Map<String, dynamic>)
          : null,
      uploaded: true,
    );
  }

  // Convert the Comment object to JSON format
  Map<String, dynamic> toJson() {
    return {
      'pk': pk,
      'text': text,
      'vision': visionPk,
      'user': user.toJson(), // Assuming User has a toJson method
      'likes_count': likesCount,
      'created_at': createdAt.toIso8601String(),
      'initial_comment': initialComment?.toJson(),
      'uploaded': uploaded,
    };
  }
}
