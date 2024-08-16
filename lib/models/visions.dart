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
      pk: response['pk'],
      title: response['title'] ?? 'Untitled Vision',
      thumbnail: response['thumbnail'] ?? '',
      description: response['description'] ?? 'No description provided',
      views: response['views'] ?? 0,
      url: response['url'] ?? '',
      creator: response['creator'] != null
          ? Creator.fromJsonWithoutStats(response['creator'])
          : null,
      likes: response['likes'] ?? 0,
      interests: (response['interests'] as List<dynamic>?)
          ?.map((item) => item.toString())
          .toList(),
      live: response['live'] ?? false,
      aspectRatio: response['aspect_ratio']?.toString(),
      createdAt: DateTime.parse(response['created_at']),
      stereoMapping: response['stereo_mapping']?.toString(),
      isLocked: response['is_locked'] ?? false,
    );
  }
}
