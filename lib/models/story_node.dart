import 'package:pov/models/story_option.dart';

/// Represents a node in the interactive story.
class StoryNode {
  final String id;
  final List<StoryOption> options;
  final bool isLocalVideo;
  final String question;
  final int? pk;

  StoryNode({
    required this.id,
    this.options = const [],
    this.isLocalVideo = true,
    this.question = '',
    this.pk,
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
    );
  }

  // To JSON method
  Map<String, dynamic> toJson() => {
    'id': id,
    'options': options.map((option) => option.toJson()).toList(),
    'is_local_video': isLocalVideo,
    'question': question,
    'pk': pk,
  };
}