// ignore_for_file: non_constant_identifier_names

import 'package:flutter/material.dart';
import 'package:pov/models/hashtag.dart';

class User{
  String username;
  String token;
  String profilePicUrl;
  String bio;

  User({required this.username, required this.token, required this.profilePicUrl, required this.bio});
}

User Mo = User(profilePicUrl: 'assets/images/kid.jpg', token: '', username: 'Mothuso Malunga', bio: 'A professional DESIGNER/DEVELOPER with over 3 years of experience.');
class Creator{
  int pk;
  double subscriptionPrice;
  int totalLikes;
  int totalViews;
  int subscribers;
  String? profilePicUrl;
  String? username;
  String? bio;

  Creator({required this.pk, required this.subscriptionPrice, this.totalLikes = 0, this.totalViews = 0, required this.subscribers, this.profilePicUrl, this.username, this.bio});

  factory Creator.fromJson(Map<String, dynamic> data){
    return Creator(
      pk: data['data']['pk'],
      subscriptionPrice: double.parse(data['data']['subscription_price']), 
      totalLikes: data['stats']['total_likes'], 
      totalViews: data['stats']['total_views'], 
      subscribers: data['data']['subscriber_count'], 
      profilePicUrl: data['data']['user']['profile_picture_url'],
      username: data['data']['user']['username'],
    );

  }

  factory Creator.fromJsonWithoutStats(Map<String, dynamic> data){
    return Creator(
      pk: data['pk'],
      profilePicUrl: data['user']['profile_picture_url'],
      username: data['user']['username'],
      subscriptionPrice: double.parse(data['subscription_price']), 
      subscribers: data['subscriber_count'],
      bio: data['user']['bio']
    );

  }

}

class Spectator{
  int pk;
  List<Creator> subscriptions;
  List<HashTag> interests;
  List<int> likedVisions;
  List<int> liked_comments;

  Spectator({required this.pk, required this.subscriptions, required this.interests, required this.likedVisions, required this.liked_comments});
  
  factory Spectator.fromJson(Map<String, dynamic> data){
    List <HashTag> interests  = [];
    List <int> likedVisions = [];
    List <int> liked_comments = [];

    for (var pk in data['liked_comments']){
      liked_comments.add(pk);
    }

    for (var pk in data['liked_visions']){
      likedVisions.add(pk);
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
      liked_comments: liked_comments
    );
  }

}
