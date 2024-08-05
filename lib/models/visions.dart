import 'package:pov/models/creator.dart';
import 'package:pov/models/user.dart';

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
      title: response['title'],
      thumbnail: response['thumbnail'],
      description: response['description'],
      views: response['views'],
      url: response['url'] ?? '',
      creator: response['creator'] != null
          ? Creator.fromJsonWithoutStats(response['creator'])
          : null,
      likes: response['likes'] ?? 0,
      interests: response['interests'] != null
          ? List<String>.from(response['interests'])
          : null,
      live: response['live'] ?? false,
      aspectRatio: response['aspect_ratio'],
      createdAt: DateTime.parse(response['created_at']),
      stereoMapping: response['stereo_mapping'],
      isLocked: response['is_locked'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pk': pk,
      'title': title,
      'thumbnail': thumbnail,
      'description': description,
      'views': views,
      'url': url,
      'creator': creator?.toJson(),
      'likes': likes,
      'interests': interests,
      'live': live,
      'aspect_ratio': aspectRatio,
      'created_at': createdAt.toIso8601String(),
      'stereo_mapping': stereoMapping,
      'is_locked': isLocked,
    };
  }
}

Vision genericVision = Vision(
    pk: 0,
    title: 'Find Peace With Me POV',
    thumbnail: 'assets/images/Vader.jpg',
    views: 100,
    url: '',
    description: '',
    createdAt: DateTime.now());
List<Vision> visions = List<Vision>.generate(10, (index) => genericVision);
