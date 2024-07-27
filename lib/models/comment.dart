import 'package:pov/models/user.dart';

class Comment {
  int? pk;
  final String text; 
  final int vision_pk;
  final User user;
  int likes; 
  final DateTime created_at;
  //final int? initial_comment;
  bool? uploaded;
  //String? reply_user;

  Comment({ this.pk, required this.text, required this.vision_pk, required this.user, required this.likes, required this.created_at, this.uploaded = true});
  
  @override
  String toString(){
    return 'Comment(pk: $pk, text: $text)';
  }


  factory Comment.fromJson(Map<String, dynamic> data){
    return Comment(
      pk: data['pk'],
      text: data['text'], 
      vision_pk: data['vision'],
      user: User(
        username: data['user']['username'], 
        token: '',
        profilePicUrl: data['user']['profile_picture_url'],
        bio: ''
      ),
      likes: data['likes'],
      created_at: DateTime.parse(data['created_at']),
      uploaded: true,
      //initial_comment: data['initial_comment'],
      //reply_user: data['reply_user']

    );
  }
}


