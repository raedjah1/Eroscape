import 'package:pov/models/user.dart';

class Comment {
  int? pk;
  final String text;
  final int visionPk;
  final User user;
  int likesCount;  // Remove final modifier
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

  factory Comment.fromJson(Map<String, dynamic> data) {
    return Comment(
      pk: data['pk'],
      text: data['text'],
      visionPk: data['vision'],
      user: User(
        username: data['user']['username'],
        token: '',
        profilePicUrl: data['user']['profile_picture_url'],
        bio: '',
        signInMethod: '',
      ),
      likesCount: data['likes_count'], // Ensure the key matches the API response
      createdAt: DateTime.parse(data['created_at']),
      initialComment: data['initial_comment'] != null
          ? Comment.fromJson(data['initial_comment'])
          : null,
      uploaded: true,
    );
  }
}
