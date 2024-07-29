import 'package:pov/models/user.dart';
class Comment {
  int? pk;
  final String text;
  final int vision_pk;
  final User user;
  final int likesCount;
  final DateTime created_at;
  final Comment? initial_comment;
  bool? uploaded;

  Comment({
    this.pk,
    required this.text,
    required this.vision_pk,
    required this.user,
    required this.likesCount,
    required this.created_at,
    this.initial_comment,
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
      vision_pk: data['vision'],
      user: User(
        username: data['user']['username'],
        token: '',
        profilePicUrl: data['user']['profile_picture_url'],
        bio: '', signInMethod: '',
      ),
      likesCount: data['likesCount'],
      created_at: DateTime.parse(data['created_at']),
      initial_comment: data['initial_comment'] != null
          ? Comment.fromJson(data['initial_comment'])
          : null,
      uploaded: true,
    );
  }
}