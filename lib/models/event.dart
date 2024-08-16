import 'package:pov/models/visions.dart';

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
    return Event(
      pk: data['pk'],
      creator: data['creator'] != null ? Creator.fromJsonWithoutStats(data['creator']) : null,
      title: data['title'] ?? 'Untitled Event',
      description: data['description'] ?? 'No description provided',
      vision: data['vision'] != null ? Vision.fromJson(data['vision']) : null,
      startTime: DateTime.parse(data['start_time']),
      isSubscribedCreator: data['is_subscribed_creator'] ?? false,
      isInRemindMeList: data['is_reminded'] ?? false,
      thumbnail: data['thumbnail']?.toString(),
      remindMeCount: data['remind_me_count'] ?? 0,
    );
  }
}
