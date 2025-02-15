import 'package:hive/hive.dart';

part 'story_option.g.dart';

/// An option offered by a StoryNode: text label, nextNodeId, etc.
@HiveType(typeId: 3)
class StoryOption {
  @HiveField(0)
  final String text;
  
  @HiveField(1)
  final String? nextNodeId;
  
  @HiveField(2)
  final int? pk;

  StoryOption({
    required this.text,
    required this.nextNodeId,
    this.pk,
  });

  // From JSON factory constructor
  factory StoryOption.fromJson(Map<String, dynamic> json) {
    return StoryOption(
      text: json['text'] as String,
      nextNodeId: json['next_node']?.toString(),
      pk: json['id'] != null ? int.tryParse(json['id'].toString()) : null,
    );
  }

  // To JSON method
  Map<String, dynamic> toJson() => {
    'text': text,
    'next_node': nextNodeId,
    'pk': pk,
  };
}