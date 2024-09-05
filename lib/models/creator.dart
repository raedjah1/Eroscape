class Creator {
  int pk;
  double subscriptionPrice;
  int totalLikes;
  int totalViews;
  int subscribers;
  String? profilePicUrl;
  String? coverPicUrl;
  String? username;
  String? bio;
  bool isVerified;

  Creator({
    required this.pk,
    required this.subscriptionPrice,
    this.totalLikes = 0,
    this.totalViews = 0,
    required this.subscribers,
    this.profilePicUrl,
    this.coverPicUrl,
    this.username,
    this.bio,
    this.isVerified = false,
  });

  // Factory method to create a Creator object from JSON with error handling
  factory Creator.fromJson(Map<String, dynamic> data) {
    final user = data['user'] ?? {};

    return Creator(
      pk: data['pk'] ?? 0,  // Default to 0 if missing
      subscriptionPrice: double.tryParse(data['subscription_price']?.toString() ?? '0.0') ?? 0.0,
      totalLikes: data['stats']?['total_likes'] ?? 0,
      totalViews: data['stats']?['total_views'] ?? 0,
      subscribers: data['subscriber_count'] ?? 0,
      profilePicUrl: user['profile_picture_url'],  // Can be null
      coverPicUrl: user['cover_picture_url'],      // Can be null
      username: user['username'] ?? 'Unknown',     // Default to 'Unknown' if username is missing
      bio: user['bio'],                            // Can be null
      isVerified: user['is_verified'] ?? false,    // Default to false if not present
    );
  }

  // Factory method for cases where stats are not available
  factory Creator.fromJsonWithoutStats(Map<String, dynamic> data) {
    final user = data['user'] ?? {};

    return Creator(
      pk: data['pk'] ?? 0,
      subscriptionPrice: double.tryParse(data['subscription_price']?.toString() ?? '0.0') ?? 0.0,
      subscribers: data['subscriber_count'] ?? 0,
      profilePicUrl: user['profile_picture_url'],
      coverPicUrl: user['cover_picture_url'],
      username: user['username'] ?? 'Unknown',
      bio: user['bio'],
      isVerified: user['is_verified'] ?? false,
    );
  }

  // Convert the Creator object to JSON format
  Map<String, dynamic> toJson() {
    return {
      'pk': pk,
      'subscription_price': subscriptionPrice.toString(),
      'total_likes': totalLikes,
      'total_views': totalViews,
      'subscriber_count': subscribers,
      'profile_picture_url': profilePicUrl,
      'cover_picture_url': coverPicUrl,
      'username': username,
      'bio': bio,
      'is_verified': isVerified,
    };
  }
}

