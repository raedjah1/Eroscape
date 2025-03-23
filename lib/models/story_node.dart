import 'package:pov/models/story_option.dart';
import 'package:hive/hive.dart';

part 'story_node.g.dart';

/// Represents a node in the interactive story.
@HiveType(typeId: 2)
class StoryNode {
  @HiveField(0)
  final String id;
  
  @HiveField(1)
  final List<StoryOption> options;
  
  @HiveField(2)
  final bool isLocalVideo;
  
  @HiveField(3)
  final String question;
  
  @HiveField(4)
  final int? pk;

  @HiveField(5)
  final String? videoUrl;

  StoryNode({
    required this.id,
    this.options = const [],
    this.isLocalVideo = true,
    this.question = '',
    this.pk,
    this.videoUrl,
  });

  // From JSON factory constructor
  factory StoryNode.fromJson(Map<String, dynamic> json) {
    return StoryNode(
      id: json['id'].toString(),
      options: (json['options'] as List<dynamic>)
          .map((option) => StoryOption.fromJson(option))
          .toList(),
      isLocalVideo: json['is_local_video'] as bool? ?? true,
      question: json['question'] as String? ?? '',
      pk: json['pk'] as int?,
      videoUrl: json['video_url'] as String?,
    );
  }

  // To JSON method
  Map<String, dynamic> toJson() => {
    'id': id,
    'options': options.map((option) => option.toJson()).toList(),
    'is_local_video': isLocalVideo,
    'question': question,
    'pk': pk,
    'video_url': videoUrl,
  };
}