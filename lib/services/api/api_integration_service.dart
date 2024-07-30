// This file contains the main APIIntegrationService class which initializes and uses other services.


import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';
import '../../models/creator.dart';
import '../../models/hashtag.dart';
import '../../models/spectator.dart';
import 'auth_service.dart';
import 'profile_service.dart';
import 'vision_service.dart';
import 'event_service.dart';
import 'comment_service.dart';

import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';
import 'auth_service.dart';
import 'profile_service.dart';
import 'vision_service.dart';
import 'event_service.dart';
import 'comment_service.dart';

class APIIntegrationService extends ChangeNotifier {
  String token;
  String id;
  String username;
  Spectator? spectator;
  String profilePicUrl = '';
  Creator? creator;
  final box = GetStorage();

  late AuthService authService;
  late ProfileService profileService;
  late VisionService visionService;
  late EventService eventService;
  late CommentService commentService;

  APIIntegrationService({this.token = '', this.id = '', this.username = ''}) {
    authService = AuthService(this);
    profileService = ProfileService(this);
    visionService = VisionService(this);
    eventService = EventService(this);
    commentService = CommentService(this);
  }

  setSpectatorInterests(List<HashTag> hashtags) {
    spectator!.interests = hashtags;
    notifyListeners();
  }

// Add any common methods here
}
