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
    this.interests,
    this.live = false,
    this.aspectRatio,
    required this.createdAt,
    this.stereoMapping,
    this.isLocked = false,
  });

  factory Vision.fromJson(Map<String, dynamic> response) {
    return Vision(
      pk: response['pk'] as int,
      title: response['title'] as String? ?? 'Untitled Vision',
      thumbnail: response['thumbnail'] as String? ?? '',
      description: response['description'] as String? ?? 'No description provided',
      views: response['views'] as int? ?? 0,
      url: response['url'] as String? ?? '',
      creator: response['creator'] != null
          ? Creator.fromJsonWithoutStats(response['creator'] as Map<String, dynamic>)
          : null,
      likes: response['likes'] as int? ?? 0,
      interests: (response['interests'] as List<dynamic>?)
          ?.map((item) => item.toString())
          .toList(),
      live: response['live'] as bool? ?? false,
      aspectRatio: response['aspect_ratio']?.toString(),
      createdAt: DateTime.tryParse(response['created_at'] as String) ?? DateTime.now(),
      stereoMapping: response['stereo_mapping']?.toString(),
      isLocked: response['is_locked'] as bool? ?? false,
    );
  }
}

