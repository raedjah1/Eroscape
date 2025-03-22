class User {
  final String id;
  final String username;
  final String? profilePicUrl;
  final String? bio;
  final bool isVerified;
  final bool isCreator;
  final bool isModerator;
  final int postsCount;
  final int followersCount;
  final DateTime joinedAt;
  
  const User({
    required this.id,
    required this.username,
    this.profilePicUrl,
    this.bio,
    this.isVerified = false,
    this.isCreator = false,
    this.isModerator = false,
    this.postsCount = 0,
    this.followersCount = 0,
    required this.joinedAt,
  });
  
  // Factory constructor to create a User from JSON
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? '',
      username: json['username'] ?? '',
      profilePicUrl: json['profilePicUrl'],
      bio: json['bio'],
      isVerified: json['isVerified'] ?? false,
      isCreator: json['isCreator'] ?? false,
      isModerator: json['isModerator'] ?? false,
      postsCount: json['postsCount'] ?? 0,
      followersCount: json['followersCount'] ?? 0,
      joinedAt: json['joinedAt'] != null 
          ? DateTime.parse(json['joinedAt']) 
          : DateTime.now(),
    );
  }
  
  // Convert a User instance to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'profilePicUrl': profilePicUrl,
      'bio': bio,
      'isVerified': isVerified,
      'isCreator': isCreator,
      'isModerator': isModerator,
      'postsCount': postsCount,
      'followersCount': followersCount,
      'joinedAt': joinedAt.toIso8601String(),
    };
  }
  
  // Create a copy of this User with the given fields replaced
  User copyWith({
    String? id,
    String? username,
    String? profilePicUrl,
    String? bio,
    bool? isVerified,
    bool? isCreator,
    bool? isModerator,
    int? postsCount,
    int? followersCount,
    DateTime? joinedAt,
  }) {
    return User(
      id: id ?? this.id,
      username: username ?? this.username,
      profilePicUrl: profilePicUrl ?? this.profilePicUrl,
      bio: bio ?? this.bio,
      isVerified: isVerified ?? this.isVerified,
      isCreator: isCreator ?? this.isCreator,
      isModerator: isModerator ?? this.isModerator,
      postsCount: postsCount ?? this.postsCount,
      followersCount: followersCount ?? this.followersCount,
      joinedAt: joinedAt ?? this.joinedAt,
    );
  }

  // Static method to generate mock users
  static List<User> getMockUsers() {
    return [
      User(
        id: '1',
        username: 'tech_guru',
        profilePicUrl: 'https://i.pravatar.cc/150?img=1',
        bio: 'Technology enthusiast and developer',
        isVerified: true,
        isCreator: true,
        postsCount: 87,
        followersCount: 1250,
        joinedAt: DateTime.now().subtract(const Duration(days: 365)),
      ),
      User(
        id: '2',
        username: 'photo_master',
        profilePicUrl: 'https://i.pravatar.cc/150?img=2',
        bio: 'Professional photographer | Travel lover',
        isVerified: true,
        isCreator: true,
        postsCount: 134,
        followersCount: 2300,
        joinedAt: DateTime.now().subtract(const Duration(days: 300)),
      ),
      User(
        id: '3',
        username: 'wanderlust',
        profilePicUrl: 'https://i.pravatar.cc/150?img=3',
        bio: 'Exploring the world one step at a time',
        isVerified: false,
        isCreator: false,
        postsCount: 42,
        followersCount: 780,
        joinedAt: DateTime.now().subtract(const Duration(days: 180)),
      ),
      User(
        id: '4',
        username: 'chef_delights',
        profilePicUrl: 'https://i.pravatar.cc/150?img=4',
        bio: 'Culinary artist sharing recipes and food adventures',
        isVerified: true,
        isCreator: true,
        isModerator: true,
        postsCount: 156,
        followersCount: 4500,
        joinedAt: DateTime.now().subtract(const Duration(days: 420)),
      ),
      User(
        id: '5',
        username: 'fitness_pro',
        profilePicUrl: 'https://i.pravatar.cc/150?img=5',
        bio: 'Certified personal trainer | Wellness advocate',
        isVerified: true,
        isCreator: true,
        postsCount: 98,
        followersCount: 3200,
        joinedAt: DateTime.now().subtract(const Duration(days: 250)),
      ),
    ];
  }
} 