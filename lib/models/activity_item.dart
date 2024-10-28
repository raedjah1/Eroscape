import 'package:pov/models/creator.dart';

class ActivityItem {
  final int pk;
  final Creator creator;
  final String text;
  final DateTime createdAt;
  final String? imageUrl;

  ActivityItem({
    required this.pk,
    required this.creator,
    required this.text,
    required this.createdAt,
    this.imageUrl,
  });

  factory ActivityItem.fromJson(Map<String, dynamic> json) {
    return ActivityItem(
      pk: json['pk'],
      creator: Creator.fromJsonWithoutStats(json['creator']),
      text: json['text'],
      createdAt: DateTime.parse(json['created_at']),
      imageUrl: json['image_url'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pk': pk,
      'creator': {
        'pk': creator.pk,
        'user': {
          'profile_picture_url': creator.profilePicUrl,
          'username': creator.username,
          'bio': creator.bio,
          'is_verified': creator.isVerified,
        },
        'subscription_price': creator.subscriptionPrice.toString(),
        'subscriber_count': creator.subscribers,
      },
      'text': text,
      'created_at': createdAt.toIso8601String(),
      'image_url': imageUrl,
    };
  }

  @override
  String toString() {
    return 'ActivityItem(pk: $pk, creator: ${creator.username}, text: $text, createdAt: $createdAt, imageUrl: $imageUrl)';
  }
}