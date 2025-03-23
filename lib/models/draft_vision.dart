import 'package:hive/hive.dart';
import 'package:pov/models/story_node.dart';

part 'draft_vision.g.dart';

@HiveType(typeId: 1)
class DraftVision extends HiveObject {
  @HiveField(0)
  final String title;

  @HiveField(1)
  final String description;

  @HiveField(2)
  final String thumbnailPath;

  @HiveField(3)
  final String videoPath;

  @HiveField(4)
  final List<String> hashtags;

  @HiveField(5)
  final bool isHighlight;

  @HiveField(6)
  final String aspectRatio;

  @HiveField(7)
  final String stereoMapping;

  @HiveField(8)
  final String maxResolution;

  @HiveField(9)
  final DateTime createdAt;

  @HiveField(10)
  final bool isGoogleDrive;

  @HiveField(11)
  final String? googleDriveFileId;

  @HiveField(12)
  final List<StoryNode>? storyNodes;

  @HiveField(13)
  final String accessType;

  @HiveField(14)
  final double? priceCredits;

  DraftVision({
    required this.title,
    required this.description,
    required this.thumbnailPath,
    required this.videoPath,
    required this.hashtags,
    this.isHighlight = false,
    required this.aspectRatio,
    required this.stereoMapping,
    required this.maxResolution,
    required this.createdAt,
    this.isGoogleDrive = false,
    this.googleDriveFileId,
    this.storyNodes,
    this.accessType = 'free',
    this.priceCredits,
  });

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'thumbnailPath': thumbnailPath,
      'videoPath': videoPath,
      'hashtags': hashtags,
      'isHighlight': isHighlight,
      'aspectRatio': aspectRatio,
      'stereoMapping': stereoMapping,
      'maxResolution': maxResolution,
      'createdAt': createdAt.toIso8601String(),
      'isGoogleDrive': isGoogleDrive,
      'googleDriveFileId': googleDriveFileId,
      'storyNodes': storyNodes?.map((node) => node.toJson()).toList(),
      'accessType': accessType,
      'priceCredits': priceCredits,
    };
  }

  factory DraftVision.fromJson(Map<String, dynamic> json) {
    return DraftVision(
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      thumbnailPath: json['thumbnailPath'] ?? '',
      videoPath: json['videoPath'] ?? '',
      hashtags: List<String>.from(json['hashtags'] ?? []),
      isHighlight: json['isHighlight'] ?? false,
      aspectRatio: json['aspectRatio'] ?? '16:9',
      stereoMapping: json['stereoMapping'] ?? 'Normal',
      maxResolution: json['maxResolution'] ?? '2160p',
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : DateTime.now(),
      isGoogleDrive: json['isGoogleDrive'] ?? false,
      googleDriveFileId: json['googleDriveFileId'],
      storyNodes: json['storyNodes'] != null
          ? (json['storyNodes'] as List).map((node) => StoryNode.fromJson(node)).toList()
          : null,
      accessType: json['accessType'] ?? 'free',
      priceCredits: json['priceCredits'],
    );
  }
} 