import 'package:pov/models/comment.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/hashtag.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/models/user.dart';

class Spectator {
  int pk;
  User? user;
  bool isPremium;
  List<Creator> subscriptions;
  List<Vision> likedVisions;
  List<Vision> watchLater;
  List<Comment> likedComments;
  List<Vision> watchHistory;
  List<HashTag> interests;
  String? stripeCustomerId;

  Spectator({
    required this.pk,
    this.user,
    this.isPremium = false,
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
    // Handle user data that can be either a string (username) or a map (full user object)
    User? user;
    if (data['user'] != null) {
      
        user = User.fromJson(data['user']);
    }

    // Safely parse lists, ensuring no null errors
    List<HashTag> interests = (data['interests'] as List?)
        ?.map((interest) => HashTag(name: interest.toString()))
        .toList() ??
        [];

    List<Vision> likedVisions = (data['liked_visions'] as List?)
        ?.map((visionData) => Vision.fromJson(
            visionData is Map<String, dynamic> 
                ? visionData 
                : {'id': visionData}))
        .toList() ??
        [];

    List<Vision> watchHistory = (data['watch_history'] as List?)
        ?.map((historyData) => Vision.fromJson(
            historyData is Map<String, dynamic>
                ? historyData
                : {'id': historyData}))
        .toList() ??
        [];

    List<Vision> watchLater = (data['watch_later'] as List?)
        ?.map((laterData) => Vision.fromJson(
            laterData is Map<String, dynamic>
                ? laterData
                : {'id': laterData}))
        .toList() ??
        [];

    List<Comment> likedComments = (data['liked_comments'] as List?)
        ?.map((commentData) => Comment.fromJson(
            commentData is Map<String, dynamic>
                ? commentData
                : {'id': commentData}))
        .toList() ??
        [];

    List<Creator> subs = (data['subscriptions'] as List?)
        ?.map((subData) => Creator.fromJsonWithoutStats(
            subData is Map<String, dynamic>
                ? subData
                : {'id': subData}))
        .toList() ??
        [];

    return Spectator(
      pk: data['pk'] ?? 0,
      user: user,
      isPremium: data['is_premium'] ?? false,
      interests: interests,
      subscriptions: subs,
      likedVisions: likedVisions,
      likedComments: likedComments,
      watchHistory: watchHistory,
      watchLater: watchLater,
      stripeCustomerId: data['stripe_customer_id'],
    );
  }

  // Convert the Spectator object to JSON format
  Map<String, dynamic> toJson() {
    return {
      'pk': pk,
      'user': user?.toJson(),
      'is_premium': isPremium,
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
