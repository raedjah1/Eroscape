import 'creator.dart';
import 'story_node.dart';
import 'package:flutter/foundation.dart';

class Vision {
  final int pk;
  final String title;
  final String thumbnail;
  final Creator? creator;
  final int views;
  final String url;
  final int likes;
  final int dislikes;
  final bool live;
  final String? aspectRatio;
  final String? stereoMapping;
  final String description;
  final String status;
  bool isLocked = false;
  final bool isLiked;
  final bool isDisliked;
  final DateTime createdAt;
  final bool isInteractive;
  final bool isHighlight;
  final List<StoryNode>? storyNodes;
  final List<String>? interests;
  final DateTime? watchedAt;
  final int commentCount;
  final String? cameraType;
  final String? quality;
  final String accessType;
  final double? ppvPrice;
  final double? tipsReceived;
  final int tipCount;
  final int duration;
  bool isDeleting = false;

  Vision({
    required this.pk,
    required this.title,
    required this.thumbnail,
    this.creator,
    required this.views,
    required this.url,
    required this.likes,
    this.dislikes = 0,
    required this.live,
    this.aspectRatio,
    this.stereoMapping,
    required this.description,
    required this.status,
    required this.isLocked,
    required this.isLiked,
    this.isDisliked = false,
    required this.createdAt,
    this.isInteractive = false,
    this.isHighlight = false,
    this.storyNodes,
    this.interests,
    this.watchedAt,
    this.commentCount = 0,
    this.cameraType,
    this.quality,
    this.accessType = 'free',
    this.ppvPrice,
    this.tipsReceived,
    this.tipCount = 0,
    this.duration = 0,
    this.isDeleting = false,
  });

  factory Vision.fromJson(Map<String, dynamic> json) {
    debugPrint('Vision.fromJson raw interests: ${json['interests']}');
    final interests = json['interests'] != null 
        ? List<String>.from(json['interests'])
        : null;
    debugPrint('Vision.fromJson parsed interests: $interests');
    
    return Vision(
      pk: json['pk'] ?? 0,
      title: json['title'] ?? '',
      thumbnail: json['thumbnail'] ?? '',
      creator: json['creator'] != null ? Creator.fromJson(json['creator']) : null,
      views: json['views'] ?? 0,
      url: json['url'] ?? '',
      likes: json['likes'] ?? 0,
      dislikes: json['dislikes'] ?? 0,
      live: json['live'] ?? false,
      aspectRatio: json['aspect_ratio'],
      stereoMapping: json['stereo_mapping'],
      description: json['description'] ?? '',
      status: json['status'] ?? '',
      isLocked: json['is_locked'] ?? false,
      isLiked: json['is_liked'] ?? false,
      isDisliked: json['is_disliked'] ?? false,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : DateTime.now(),
      isInteractive: json['is_interactive'] ?? false,
      isHighlight: json['is_highlight'] ?? false,
      storyNodes: json['story_nodes'] != null
          ? (json['story_nodes'] as List)
              .map((node) => StoryNode.fromJson(node))
              .toList()
          : null,
      interests: interests,
      watchedAt: json['watched_at'] != null ? DateTime.parse(json['watched_at']) : null,
      commentCount: json['comment_count'] ?? 0,
      cameraType: json['camera_type'] ?? 'Phone',
      quality: json['quality'],
      accessType: json['access_type'] ?? 'free',
      ppvPrice: json['ppv_price'] != null ? double.parse(json['ppv_price'].toString()) : null,
      tipsReceived: json['tips_received'] != null ? double.parse(json['tips_received'].toString()) : null,
      tipCount: json['tip_count'] ?? 0,
      duration: json['duration'] != null ? int.parse(json['duration'].toString()) : 0,
      isDeleting: json['is_deleting'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pk': pk,
      'title': title,
      'thumbnail': thumbnail,
      'creator': creator?.toJson(),
      'views': views,
      'url': url,
      'likes': likes,
      'dislikes': dislikes,
      'live': live,
      'aspect_ratio': aspectRatio,
      'stereo_mapping': stereoMapping,
      'description': description,
      'status': status,
      'is_locked': isLocked,
      'is_liked': isLiked,
      'is_disliked': isDisliked,
      'created_at': createdAt.toIso8601String(),
      'is_interactive': isInteractive,
      'is_highlight': isHighlight,
      'story_nodes': storyNodes?.map((node) => node.toJson()).toList(),
      'interests': interests,
      'watched_at': watchedAt?.toIso8601String(),
      'comment_count': commentCount,
      'camera_type': cameraType,
      'quality': quality,
      'access_type': accessType,
      'ppv_price': ppvPrice,
      'tips_received': tipsReceived,
      'tip_count': tipCount,
      'duration': duration,
      'is_deleting': isDeleting,
    };
  }

  @override
  String toString() {
    return '''Vision {
      pk: $pk,
      title: $title,
      creator: ${creator?.username},
      views: $views,
      likes: $likes,
      dislikes: $dislikes,
      live: $live,
      description: $description,
      interests: $interests,
      status: $status,
      isLocked: $isLocked,
      isLiked: $isLiked,
      isDisliked: $isDisliked,
      isInteractive: $isInteractive,
      isHighlight: $isHighlight,
      commentCount: $commentCount,
      accessType: $accessType,
      ppvPrice: $ppvPrice,
      tipsReceived: $tipsReceived,
      tipCount: $tipCount,
      duration: $duration
    }''';
  }
}
