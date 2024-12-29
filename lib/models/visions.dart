import 'creator.dart';

class Vision {
  int pk;
  String title;
  String thumbnail;
  String description;
  int views;
  String url;
  Creator? creator;
  int likes;
  int comments;
  List<String>? interests;
  bool live;
  String? aspectRatio;
  DateTime createdAt;
  String? stereoMapping;
  bool isLocked;

  Vision({
    required this.pk,
    required this.title,
    required this.thumbnail,
    required this.description,
    required this.views,
    required this.url,
    this.creator,
    this.likes = 0,
    this.comments = 0,
    this.interests,
    this.live = false,
    this.aspectRatio,
    required this.createdAt,
    this.stereoMapping,
    this.isLocked = false,
  });

  // Factory method to create a Vision object from JSON
  factory Vision.fromJson(Map<String, dynamic> response) {
    return Vision(
      pk: response['pk'] as int? ?? 0, // Default to 0 if pk is missing
      title: response['title'] as String? ?? 'Untitled Vision',
      thumbnail: response['thumbnail'] as String? ?? '',
      description: response['description'] as String? ?? 'No description provided',
      views: response['views'] as int? ?? 0,
      url: response['url'] as String? ?? '',
      creator: response['creator'] != null
          ? Creator.fromJsonWithoutStats(response['creator'] as Map<String, dynamic>)
          : null,
      likes: response['likes'] as int? ?? 0,
      comments: response['comments'] as int? ?? 0,
      interests: (response['interests'] as List<dynamic>?)
          ?.map((item) => item.toString())
          .toList(),
      live: response['live'] as bool? ?? false,
      aspectRatio: response['aspect_ratio']?.toString(),
      createdAt: DateTime.tryParse(response['created_at'] as String? ?? '') ?? DateTime.now(),
      stereoMapping: response['stereo_mapping']?.toString(),
      isLocked: response['is_locked'] as bool? ?? false,
    );
  }

  // Convert the Vision object to JSON format
  Map<String, dynamic> toJson() {
    return {
      'pk': pk,
      'title': title,
      'thumbnail': thumbnail,
      'description': description,
      'views': views,
      'url': url,
      'creator': creator?.toJson(), // Safely convert creator to JSON
      'likes': likes,
      'comments': comments,
      'interests': interests,
      'live': live,
      'aspect_ratio': aspectRatio,
      'created_at': createdAt.toIso8601String(),
      'stereo_mapping': stereoMapping,
      'is_locked': isLocked,
    };
  }
}
