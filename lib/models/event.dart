import 'package:pov/models/visions.dart';
import 'dart:convert';

import 'creator.dart';

class Event {
  int pk;
  Creator? creator;
  String title;
  String description;
  Vision? vision;
  DateTime startTime;
  bool isSubscribedCreator;
  bool isInRemindMeList;
  String? thumbnail;
  int? remindMeCount;

  Event({
    required this.pk,
    this.creator,
    required this.title,
    required this.description,
    this.vision,
    required this.startTime,
    this.isSubscribedCreator = false,
    required this.isInRemindMeList,
    this.thumbnail,
    this.remindMeCount,
  });

  factory Event.fromJson(Map<String, dynamic> data) {
    // Ensure title and description are properly decoded from UTF-8 if needed
    String title = '';
    if (data['title'] != null) {
      if (data['title'] is String) {
        title = data['title'];
      } else {
        try {
          // Try to handle cases where text might be encoded differently
          title = utf8.decode(utf8.encode(data['title'].toString()));
        } catch (e) {
          title = data['title'].toString();
        }
      }
    } else {
      title = 'Untitled Event';
    }

    String description = '';
    if (data['description'] != null) {
      if (data['description'] is String) {
        description = data['description'];
      } else {
        try {
          // Try to handle cases where text might be encoded differently
          description = utf8.decode(utf8.encode(data['description'].toString()));
        } catch (e) {
          description = data['description'].toString();
        }
      }
    } else {
      description = 'No description provided';
    }

    return Event(
      pk: data['pk'],
      creator: data['creator'] != null ? Creator.fromJsonWithoutStats(data['creator']) : null,
      title: title,
      description: description,
      vision: data['vision'] != null ? Vision.fromJson(data['vision']) : null,
      startTime: DateTime.parse(data['start_time']),
      isSubscribedCreator: data['is_subscribed_creator'] ?? false,
      isInRemindMeList: data['is_reminded'] ?? false,
      thumbnail: data['thumbnail']?.toString(),
      remindMeCount: data['remind_me_count'] ?? 0,
    );
  }
}
