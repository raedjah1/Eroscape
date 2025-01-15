class User {
  final int pk;
  String username;
  String token;
  String profilePicUrl;
  String coverPictureUrl;
  bool isSpectator;
  bool isCreator;
  String signInMethod;
  String bio;
  bool isVerified;

  User({
    required this.pk,
    required this.username,
    required this.token,
    this.profilePicUrl = 'https://res.cloudinary.com/pov/image/upload/v1667553173/defaultPic_s89yno.png',
    this.coverPictureUrl = 'https://res.cloudinary.com/pov/image/upload/v1667553173/defaultPic_s89yno.png',
    this.isSpectator = false,
    this.isCreator = false,
    this.bio = '',
    required this.signInMethod,
    this.isVerified = false,
  });

  // Factory method for creating a User object from JSON with error handling
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      pk: json['pk'] as int? ?? 0,
      username: json['username'] as String? ?? 'Unknown User',
      token: json['token'] as String? ?? '', // Default to empty token if missing
      profilePicUrl: json['profile_pic_url'] as String? ?? 'https://res.cloudinary.com/pov/image/upload/v1667553173/defaultPic_s89yno.png',
      coverPictureUrl: json['cover_picture_url'] as String? ?? 'https://res.cloudinary.com/pov/image/upload/v1667553173/defaultPic_s89yno.png',
      isSpectator: json['is_spectator'] as bool? ?? false,
      isCreator: json['is_creator'] as bool? ?? false,
      bio: json['bio'] as String? ?? '',
      signInMethod: json['sign_in_method'] as String? ?? 'email', // Default to 'email'
      isVerified: json['creator'] != null ? (json['creator']['is_verified'] as bool? ?? false) : false,
    );
  }

  // Convert the User object to JSON format
  Map<String, dynamic> toJson() {
    return {
      'pk': pk,
      'username': username,
      'token': token,
      'profile_pic_url': profilePicUrl,
      'cover_picture_url': coverPictureUrl,
      'is_spectator': isSpectator,
      'is_creator': isCreator,
      'bio': bio,
      'sign_in_method': signInMethod,
      'is_verified': isVerified,
    };
  }

  static const List<String> signInMethods = ['apple', 'google', 'facebook', 'email'];
}

// Example usage
User Mo = User(
  pk: 1,
  profilePicUrl: 'assets/images/kid.jpg',
  token: '',
  username: 'Mothuso Malunga',
  bio: 'A professional DESIGNER/DEVELOPER with over 3 years of experience.',
  signInMethod: 'password',
  isVerified: false,
);
