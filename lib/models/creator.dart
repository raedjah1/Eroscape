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

  Creator(
      {required this.pk,
      required this.subscriptionPrice,
      this.totalLikes = 0,
      this.totalViews = 0,
      required this.subscribers,
      this.profilePicUrl,
      this.coverPicUrl,
      this.username,
      this.bio,
      this.isVerified = false});

  factory Creator.fromJson(Map<String, dynamic> data) {
    return Creator(
      pk: data['data']['pk'],
      subscriptionPrice: double.parse(data['data']['subscription_price']),
      totalLikes: data['stats']['total_likes'],
      totalViews: data['stats']['total_views'],
      subscribers: data['data']['subscriber_count'],
      profilePicUrl: data['data']['user']['profile_picture_url'],
      coverPicUrl: data['data']['user']['cover_picture_url'],
      username: data['data']['user']['username'],
      isVerified: data['data']['user']['is_verified'] ?? false,
    );
  }

  factory Creator.fromJsonWithoutStats(Map<String, dynamic> data) {
    return Creator(
      pk: data['pk'],
      profilePicUrl: data['user']['profile_picture_url'],
      coverPicUrl: data['user']['cover_picture_url'],
      username: data['user']['username'],
      subscriptionPrice: double.parse(data['subscription_price']),
      subscribers: data['subscriber_count'],
      bio: data['user']['bio'],
      isVerified: data['user']['is_verified'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pk': pk,
      'subscription_price': subscriptionPrice.toString(),
      'total_likes': totalLikes,
      'total_views': totalViews,
      'subscribers': subscribers,
      'profile_picture_url': profilePicUrl,
      'cover_picture_url': coverPicUrl,
      'username': username,
      'bio': bio,
      'is_verified': isVerified,
    };
  }
}
