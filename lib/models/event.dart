import 'package:pov/models/creator.dart';
import 'package:pov/models/visions.dart';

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
      title: data['title'],
      description: data['description'],
      vision: data['vision'] != null ? Vision.fromJson(data['vision']) : null,
      startTime: DateTime.parse(data['start_time']),
      isSubscribedCreator: data['is_subscribed_creator'] ?? false,
      isInRemindMeList: data['is_reminded'],
      thumbnail: data['thumbnail'],
      remindMeCount: data['remind_me_count'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pk': pk,
      'creator': creator?.toJson(),
      'title': title,
      'description': description,
      'vision': vision?.toJson(),
      'start_time': startTime.toIso8601String(),
      'is_subscribed_creator': isSubscribedCreator,
      'is_reminded': isInRemindMeList,
      'thumbnail': thumbnail,
      'remind_me_count': remindMeCount,
    };
  }
}

List<Event> events = [
  Event(
    pk: 0,
    startTime: DateTime.now(),
    title: 'Coachella After Party',
    description: 'Experience the ultimate after-party following the Coachella music festival. Join us for an unforgettable night of music, dancing, and celebration!',
    isInRemindMeList: false
  ), 
];