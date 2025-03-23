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
  List<String> interests;
  bool isSubscribed;
  DateTime? subscriptionEndDate;
  DateTime? subscriptionRenewalDate;
  String? subscriptionType;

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
    this.interests = const [],
    this.isSubscribed = false,
    this.subscriptionEndDate,
    this.subscriptionRenewalDate,
    this.subscriptionType,
  });

  // Factory method to create a Creator object from JSON with error handling
  factory Creator.fromJson(Map<String, dynamic> data) {
    final user = data['user'] ?? {};
    
    // Handle interests - could be a list of strings or a list of maps with 'name' field
    List<String> parseInterests(dynamic interestsData) {
      if (interestsData == null) return [];
      
      if (interestsData is List) {
        return interestsData.map((interest) {
          if (interest is String) return interest;
          if (interest is Map) return interest['name']?.toString() ?? '';
          return '';
        }).where((interest) => interest.isNotEmpty).toList();
      }
      return [];
    }

    // Parse dates if they exist
    DateTime? parseDate(String? dateString) {
      if (dateString == null || dateString.isEmpty) return null;
      try {
        return DateTime.parse(dateString);
      } catch (e) {
        return null;
      }
    }

    return Creator(
      pk: data['pk'] ?? 0,
      subscriptionPrice: double.tryParse(data['subscription_price']?.toString() ?? '0.0') ?? 0.0,
      totalLikes: data['stats']?['total_likes'] ?? 0,
      totalViews: data['stats']?['total_views'] ?? 0,
      subscribers: data['subscriber_count'] ?? 0,
      profilePicUrl: user['profile_picture_url'],
      coverPicUrl: user['cover_picture_url'],
      username: user['username'] ?? 'Unknown',
      bio: user['bio'],
      isVerified: user['is_verified'] ?? false,
      interests: parseInterests(data['interests']),
      isSubscribed: data['is_subscribed'] ?? false,
      subscriptionEndDate: parseDate(data['subscription_end_date']),
      subscriptionRenewalDate: parseDate(data['subscription_renewal_date']),
      subscriptionType: data['subscription_type'],
    );
  }

  // Factory method for cases where stats are not available
  factory Creator.fromJsonWithoutStats(Map<String, dynamic> data) {
    final user = data['user'] ?? {};
    
    // Handle interests parsing
    List<String> parseInterests(dynamic interestsData) {
      if (interestsData == null) return [];
      
      if (interestsData is List) {
        return interestsData.map((interest) {
          if (interest is String) return interest;
          if (interest is Map) return interest['name']?.toString() ?? '';
          return '';
        }).where((interest) => interest.isNotEmpty).toList();
      }
      return [];
    }

    // Parse dates if they exist
    DateTime? parseDate(String? dateString) {
      if (dateString == null || dateString.isEmpty) return null;
      try {
        return DateTime.parse(dateString);
      } catch (e) {
        return null;
      }
    }

    return Creator(
      pk: data['pk'] ?? 0,
      subscriptionPrice: double.tryParse(data['subscription_price']?.toString() ?? '0.0') ?? 0.0,
      subscribers: data['subscriber_count'] ?? 0,
      profilePicUrl: user['profile_picture_url'],
      coverPicUrl: user['cover_picture_url'],
      username: user['username'] ?? 'Unknown',
      bio: user['bio'],
      isVerified: user['is_verified'] ?? false,
      interests: parseInterests(data['interests']),
      isSubscribed: data['is_subscribed'] ?? false,
      subscriptionEndDate: parseDate(data['subscription_end_date']),
      subscriptionRenewalDate: parseDate(data['subscription_renewal_date']),
      subscriptionType: data['subscription_type'],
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
      'interests': interests,
      'is_subscribed': isSubscribed,
      'subscription_end_date': subscriptionEndDate?.toIso8601String(),
      'subscription_renewal_date': subscriptionRenewalDate?.toIso8601String(),
      'subscription_type': subscriptionType,
    };
  }

  // Add copyWith method to create a copy with optional parameter updates
  Creator copyWith({
    int? pk,
    double? subscriptionPrice,
    int? totalLikes,
    int? totalViews,
    int? subscribers,
    String? profilePicUrl,
    String? coverPicUrl,
    String? username,
    String? bio,
    bool? isVerified,
    List<String>? interests,
    bool? isSubscribed,
    DateTime? subscriptionEndDate,
    DateTime? subscriptionRenewalDate,
    String? subscriptionType,
  }) {
    return Creator(
      pk: pk ?? this.pk,
      subscriptionPrice: subscriptionPrice ?? this.subscriptionPrice,
      totalLikes: totalLikes ?? this.totalLikes,
      totalViews: totalViews ?? this.totalViews,
      subscribers: subscribers ?? this.subscribers,
      profilePicUrl: profilePicUrl ?? this.profilePicUrl,
      coverPicUrl: coverPicUrl ?? this.coverPicUrl,
      username: username ?? this.username,
      bio: bio ?? this.bio,
      isVerified: isVerified ?? this.isVerified,
      interests: interests ?? this.interests,
      isSubscribed: isSubscribed ?? this.isSubscribed,
      subscriptionEndDate: subscriptionEndDate ?? this.subscriptionEndDate,
      subscriptionRenewalDate: subscriptionRenewalDate ?? this.subscriptionRenewalDate,
      subscriptionType: subscriptionType ?? this.subscriptionType,
    );
  }
}
