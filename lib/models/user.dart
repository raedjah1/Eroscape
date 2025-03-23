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
    // Handle nested user data
    final userData = json['id'] != null ? json : json['user'] ?? json;
    
    return User(
      pk: userData['id'] as int? ?? userData['pk'] as int? ?? 0,
      username: userData['username'] as String? ?? 'Unknown User',
      token: userData['token'] as String? ?? '', // Default to empty token if missing
      profilePicUrl: userData['profile_picture_url'] ?? userData['profile_pic_url'] ?? 'https://res.cloudinary.com/pov/image/upload/v1667553173/defaultPic_s89yno.png',
      coverPictureUrl: userData['cover_picture_url'] as String? ?? 'https://res.cloudinary.com/pov/image/upload/v1667553173/defaultPic_s89yno.png',
      isSpectator: userData['is_spectator'] as bool? ?? false,
      isCreator: userData['is_creator'] as bool? ?? false,
      bio: userData['bio'] as String? ?? '',
      signInMethod: userData['sign_in_method'] as String? ?? 'email', // Default to 'email'
      isVerified: userData['is_verified'] as bool? ?? false,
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
