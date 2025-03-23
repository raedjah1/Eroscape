import 'package:flutter/material.dart';
import 'user.dart';
import 'post.dart';

class DiscussionTopic {
  final String id;
  final String title;
  final String description;
  final String imageUrl;
  final List<Color> backgroundGradient;
  final int postsCount;
  final int participantsCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<String> tags;
  final bool isOfficial;
  final bool isFeatured;
  final bool isJoined;
  final bool isModerated;
  final List<User>? moderators;
  final List<Post>? recentPosts;
  
  const DiscussionTopic({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.backgroundGradient,
    required this.postsCount,
    required this.participantsCount,
    required this.createdAt,
    required this.updatedAt,
    required this.tags,
    this.isOfficial = false,
    this.isFeatured = false,
    this.isJoined = false,
    this.isModerated = true,
    this.moderators,
    this.recentPosts,
  });
  
  // Factory constructor to create a DiscussionTopic from JSON
  factory DiscussionTopic.fromJson(Map<String, dynamic> json) {
    // Convert color values from strings to Color objects
    List<Color> gradientColors = [];
    if (json['backgroundGradient'] != null) {
      gradientColors = (json['backgroundGradient'] as List)
          .map((colorHex) => Color(int.parse(colorHex.toString().replaceAll('#', '0xFF'))))
          .toList();
    } else {
      // Default gradient if none provided
      gradientColors = [Colors.blue.shade800, Colors.blue.shade500];
    }
    
    // Parse moderators if available
    List<User>? moderators;
    if (json['moderators'] != null) {
      moderators = (json['moderators'] as List)
          .map((moderator) => User.fromJson(moderator))
          .toList();
    }
    
    // Parse recent posts if available
    List<Post>? recentPosts;
    if (json['recentPosts'] != null) {
      recentPosts = (json['recentPosts'] as List)
          .map((post) => Post.fromJson(post))
          .toList();
    }
    
    return DiscussionTopic(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
      backgroundGradient: gradientColors,
      postsCount: json['postsCount'] ?? 0,
      participantsCount: json['participantsCount'] ?? 0,
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt']) 
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null 
          ? DateTime.parse(json['updatedAt'])
          : DateTime.now(),
      tags: json['tags'] != null 
          ? List<String>.from(json['tags'])
          : [],
      isOfficial: json['isOfficial'] ?? false,
      isFeatured: json['isFeatured'] ?? false,
      isJoined: json['isJoined'] ?? false,
      isModerated: json['isModerated'] ?? true,
      moderators: moderators,
      recentPosts: recentPosts,
    );
  }
  
  // Convert a DiscussionTopic instance to a JSON map
  Map<String, dynamic> toJson() {
    // Convert Color objects to hex strings
    final List<String> gradientColors = backgroundGradient
        .map((color) => '#${color.value.toRadixString(16).substring(2).toUpperCase()}')
        .toList();
    
    return {
      'id': id,
      'title': title,
      'description': description,
      'imageUrl': imageUrl,
      'backgroundGradient': gradientColors,
      'postsCount': postsCount,
      'participantsCount': participantsCount,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'tags': tags,
      'isOfficial': isOfficial,
      'isFeatured': isFeatured,
      'isJoined': isJoined,
      'isModerated': isModerated,
      'moderators': moderators?.map((user) => user.toJson()).toList(),
      'recentPosts': recentPosts?.map((post) => post.toJson()).toList(),
    };
  }
  
  // Create a copy of this DiscussionTopic with the given fields replaced
  DiscussionTopic copyWith({
    String? id,
    String? title,
    String? description,
    String? imageUrl,
    List<Color>? backgroundGradient,
    int? postsCount,
    int? participantsCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<String>? tags,
    bool? isOfficial,
    bool? isFeatured,
    bool? isJoined,
    bool? isModerated,
    List<User>? moderators,
    List<Post>? recentPosts,
  }) {
    return DiscussionTopic(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      backgroundGradient: backgroundGradient ?? this.backgroundGradient,
      postsCount: postsCount ?? this.postsCount,
      participantsCount: participantsCount ?? this.participantsCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      tags: tags ?? this.tags,
      isOfficial: isOfficial ?? this.isOfficial,
      isFeatured: isFeatured ?? this.isFeatured,
      isJoined: isJoined ?? this.isJoined,
      isModerated: isModerated ?? this.isModerated,
      moderators: moderators ?? this.moderators,
      recentPosts: recentPosts ?? this.recentPosts,
    );
  }

  // Static method to generate mock data
  static List<DiscussionTopic> getMockTopics() {
    return [
      DiscussionTopic(
        id: '1',
        title: 'Technology',
        description: 'Discuss the latest tech trends and innovations',
        imageUrl: 'https://images.unsplash.com/photo-1519389950473-47ba0277781c',
        backgroundGradient: [Colors.blue.shade800, Colors.blue.shade500],
        postsCount: 1245,
        participantsCount: 489,
        createdAt: DateTime.now().subtract(const Duration(days: 30)),
        updatedAt: DateTime.now().subtract(const Duration(hours: 2)),
        tags: ['tech', 'innovation', 'gadgets', 'AI'],
        isOfficial: true,
        isFeatured: true,
        isJoined: false,
      ),
      DiscussionTopic(
        id: '2',
        title: 'Photography',
        description: 'Share your best shots and techniques',
        imageUrl: 'https://images.unsplash.com/photo-1542038784456-1ea8e935640e',
        backgroundGradient: [Colors.purple.shade700, Colors.pink.shade400],
        postsCount: 872,
        participantsCount: 329,
        createdAt: DateTime.now().subtract(const Duration(days: 45)),
        updatedAt: DateTime.now().subtract(const Duration(hours: 5)),
        tags: ['photography', 'camera', 'techniques', 'editing'],
        isOfficial: false,
        isFeatured: true,
        isJoined: true,
      ),
      DiscussionTopic(
        id: '3',
        title: 'Travel',
        description: 'Explore destinations and share travel experiences',
        imageUrl: 'https://images.unsplash.com/photo-1503220317375-aaad61436b1b',
        backgroundGradient: [Colors.teal.shade800, Colors.teal.shade500],
        postsCount: 2053,
        participantsCount: 764,
        createdAt: DateTime.now().subtract(const Duration(days: 60)),
        updatedAt: DateTime.now().subtract(const Duration(hours: 1)),
        tags: ['travel', 'destinations', 'adventure', 'culture'],
        isOfficial: true,
        isFeatured: true,
        isJoined: false,
      ),
      DiscussionTopic(
        id: '4',
        title: 'Cooking',
        description: 'Share recipes and culinary discoveries',
        imageUrl: 'https://images.unsplash.com/photo-1504674900247-0877df9cc836',
        backgroundGradient: [Colors.orange.shade800, Colors.orange.shade500],
        postsCount: 1567,
        participantsCount: 612,
        createdAt: DateTime.now().subtract(const Duration(days: 20)),
        updatedAt: DateTime.now().subtract(const Duration(hours: 8)),
        tags: ['cooking', 'recipes', 'food', 'culinary'],
        isOfficial: false,
        isFeatured: false,
        isJoined: true,
      ),
      DiscussionTopic(
        id: '5',
        title: 'Fitness',
        description: 'Workout tips and health discussions',
        imageUrl: 'https://images.unsplash.com/photo-1517836357463-d25dfeac3438',
        backgroundGradient: [Colors.green.shade800, Colors.green.shade500],
        postsCount: 945,
        participantsCount: 410,
        createdAt: DateTime.now().subtract(const Duration(days: 15)),
        updatedAt: DateTime.now().subtract(const Duration(hours: 3)),
        tags: ['fitness', 'workout', 'health', 'wellness'],
        isOfficial: true,
        isFeatured: false,
        isJoined: true,
      ),
    ];
  }
} 