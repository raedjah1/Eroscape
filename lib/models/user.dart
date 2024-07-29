// ignore_for_file: non_constant_identifier_names

import 'package:pov/models/comment.dart';
import 'package:pov/models/hashtag.dart';
import 'package:pov/models/visions.dart';

class User {
  String username;
  String token;
  String profilePicUrl;
  String coverPictureUrl;
  bool isSpectator;
  bool isCreator;
  String signInMethod;
  String bio;

  User({
    required this.username,
    required this.token,
    this.profilePicUrl = 'https://res.cloudinary.com/pov/image/upload/v1667553173/defaultPic_s89yno.png',
    this.coverPictureUrl = 'https://res.cloudinary.com/pov/image/upload/v1667553173/defaultPic_s89yno.png',
    this.isSpectator = false,
    this.isCreator = false,
    this.bio = '',
    required this.signInMethod,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      username: json['username'],
      token: json['token'],
      profilePicUrl: json['profile_pic_url'] ?? 'https://res.cloudinary.com/pov/image/upload/v1667553173/defaultPic_s89yno.png',
      coverPictureUrl: json['cover_picture_url'] ?? 'https://res.cloudinary.com/pov/image/upload/v1667553173/defaultPic_s89yno.png',
      isSpectator: json['is_spectator'] ?? false,
      isCreator: json['is_creator'] ?? false,
      bio: json['bio'] ?? '',
      signInMethod: json['sign_in_method'],
    );
  }

  static const List<String> signInMethods = ['apple', 'google', 'facebook', 'email'];
}

User Mo = User(profilePicUrl: 'assets/images/kid.jpg', token: '', username: 'Mothuso Malunga', bio: 'A professional DESIGNER/DEVELOPER with over 3 years of experience.', signInMethod: 'password');