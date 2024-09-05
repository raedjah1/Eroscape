import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';// Correct import for the SubscriptionsService
import 'package:pov/services/api/subscriptions_service.dart';
import 'auth_service.dart';
import 'profile_service.dart';
import 'vision_service.dart';
import 'event_service.dart';
import 'comment_service.dart';
import '../../models/creator.dart';
import '../../models/hashtag.dart';
import '../../models/spectator.dart';

class APIIntegrationService extends ChangeNotifier {
  String token;
  String id;
  String username;
  Spectator? spectator;
  String profilePicUrl = '';
  String coverPicUrl = '';
  Creator? creator;
  final box = GetStorage();

  late AuthService authService;
  late ProfileService profileService;
  late VisionService visionService;
  late EventService eventService;
  late CommentService commentService;
  late SubscriptionsService subscriptionsService; // Correctly add the SubscriptionsService

  APIIntegrationService({this.token = '', this.id = '', this.username = ''}) {
    authService = AuthService(this);
    profileService = ProfileService(this);
    visionService = VisionService(this);
    eventService = EventService(this);
    commentService = CommentService(this);
    subscriptionsService = SubscriptionsService(this); // Correctly initialize the SubscriptionsService
  }

  setSpectatorInterests(List<HashTag> hashtags) {
    spectator!.interests = hashtags;
    notifyListeners();
  }

// Add any common methods here if necessary
}
