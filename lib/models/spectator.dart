import 'package:pov/models/comment.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/hashtag.dart';
import 'package:pov/models/visions.dart';

class Spectator{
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

  factory Spectator.fromJson(Map<String, dynamic> data){
    List <HashTag> interests  = [];
    List <Vision> likedVisions = [];
    List <Vision> watchHistory = [];
    List <Vision> watchLater = [];
    List <Comment> liked_comments = [];

    for (var pk in data['liked_comments']){
      liked_comments.add(pk);
    }

    for (var pk in data['liked_visions']){
      likedVisions.add(pk);
    }
    
    for (var pk in data['watch_history']){
      watchHistory.add(pk);
    }
    
    for (var pk in data['watch_later']){
      watchLater.add(pk);
    }

    for(var interest in data['interests']){
      interests.add(HashTag(name: interest));
    }

    List <Creator> subs = [];
    for(var sub in data['subscriptions']){
      subs.add(Creator.fromJsonWithoutStats(sub));
    }
    return Spectator(
      pk: data['pk'],
      interests: interests,
      subscriptions: subs, 
      likedVisions: likedVisions,
      likedComments: liked_comments, 
      watchHistory: watchHistory,
      watchLater: watchLater
    );
  }
}
