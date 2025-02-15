import 'package:hive/hive.dart';

part 'story_option.g.dart';

/// An option offered by a StoryNode: text label, nextNodeId, etc.
@HiveType(typeId: 3)
class StoryOption {
  @HiveField(0)
  final String text;
  
  @HiveField(1)
  final String videoUrl;
  
  @HiveField(2)
  final bool isLocalVideo;
  
  @HiveField(3)
  final String? nextNodeId;
  
  @HiveField(4)
  final int? pk;

  StoryOption({
    required this.text,
    required this.videoUrl,
    this.isLocalVideo = true,
    required this.nextNodeId,
    this.pk,
  });

  // From JSON factory constructor
  factory StoryOption.fromJson(Map<String, dynamic> json) {
    return StoryOption(
      text: json['text'] as String,
      videoUrl: json['video_url'] as String,
      isLocalVideo: json['is_local_video'] as bool? ?? true,
      nextNodeId: json['next_node']?.toString(),
      pk: json['id'] != null ? int.tryParse(json['id'].toString()) : null,
    );
  }

  // To JSON method
  Map<String, dynamic> toJson() => {
    'text': text,
    'video_url': videoUrl,
    'is_local_video': isLocalVideo,
    'next_node': nextNodeId,
    'pk': pk,
  };
}