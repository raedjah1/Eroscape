import 'package:pov/models/comment.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/hashtag.dart';
import 'package:pov/models/visions.dart';

class Spectator {
  int pk;
  List<Creator> subscriptions;
  List<Vision> likedVisions;
  List<Vision> watchLater;
  List<Comment> likedComments;
  List<Vision> watchHistory;
  List<HashTag> interests;
  String? stripeCustomerId;

  Spectator({
    required this.pk,
    required this.subscriptions,
    required this.interests,
    required this.likedVisions,
    required this.likedComments,
    required this.watchHistory,
    required this.watchLater,
    this.stripeCustomerId,
  });

  // Factory method to create a Spectator object from JSON with error handling
  factory Spectator.fromJson(Map<String, dynamic> data) {
    // Safely parse lists, ensuring no null errors
    List<HashTag> interests = (data['interests'] as List?)
        ?.map((interest) => HashTag(name: interest))
        .toList() ??
        [];

    List<Vision> likedVisions = (data['liked_visions'] as List?)
        ?.map((visionData) => Vision.fromJson(visionData))
        .toList() ??
        [];

    List<Vision> watchHistory = (data['watch_history'] as List?)
        ?.map((historyData) => Vision.fromJson(historyData))
        .toList() ??
        [];

    List<Vision> watchLater = (data['watch_later'] as List?)
        ?.map((laterData) => Vision.fromJson(laterData))
        .toList() ??
        [];

    List<Comment> likedComments = (data['liked_comments'] as List?)
        ?.map((commentData) => Comment.fromJson(commentData))
        .toList() ??
        [];

    List<Creator> subs = (data['subscriptions'] as List?)
        ?.map((subData) => Creator.fromJsonWithoutStats(subData))
        .toList() ??
        [];

    return Spectator(
      pk: data['pk'] ?? 0, // Default to 0 if pk is missing
      interests: interests,
      subscriptions: subs,
      likedVisions: likedVisions,
      likedComments: likedComments,
      watchHistory: watchHistory,
      watchLater: watchLater,
      stripeCustomerId: data['stripe_customer_id'], // Can be null
    );
  }

  // Convert the Spectator object to JSON format
  Map<String, dynamic> toJson() {
    return {
      'pk': pk,
      'subscriptions': subscriptions.map((sub) => sub.toJson()).toList(),
      'liked_visions': likedVisions.map((vision) => vision.toJson()).toList(),
      'watch_history': watchHistory.map((vision) => vision.toJson()).toList(),
      'watch_later': watchLater.map((vision) => vision.toJson()).toList(),
      'liked_comments': likedComments.map((comment) => comment.toJson()).toList(),
      'interests': interests.map((interest) => interest.name).toList(),
      'stripe_customer_id': stripeCustomerId,
    };
  }
}
