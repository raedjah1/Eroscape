/// An option offered by a StoryNode: text label, nextNodeId, etc.
class StoryOption {
  final String text;
  final String videoUrl;
  final bool isLocalVideo;
  final String? nextNodeId;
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
      nextNodeId: json['next_node_id'],
      pk: json['pk'] as int?,
    );
  }

  // To JSON method
  Map<String, dynamic> toJson() => {
    'text': text,
    'video_url': videoUrl,
    'is_local_video': isLocalVideo,
    'next_node_id': nextNodeId,
    'pk': pk,
  };
}