import 'package:pov/models/creator.dart';
import 'package:pov/models/user.dart';
import 'package:pov/models/visions.dart';

class Event{
  int pk;
  DateTime start_time;
  final String title, description;
  Creator? creator;
  Vision? vision;
  List <int>? remind_me_list;

  Event({
    required this.pk,
    required this.start_time, 
    required this.title, 
    required this.description,
    this.remind_me_list,
    this.creator,
    this.vision
  });

  factory Event.fromJson(Map<String, dynamic> data){
    List<int> rml = [];
    for (var pk in data['remind_me_list']){
      rml.add(pk);
    }
    return Event(
      pk: data['pk'],
      creator: Creator.fromJsonWithoutStats(data['creator']),
      title: data['title'],
      description: data['description'],
      start_time: DateTime.parse(data['start_time']),
      vision: Vision.fromJson(data['vision']),
      remind_me_list: rml
    );
  }
}

List<Event> events = [
  Event(
    pk: 0,
        start_time: DateTime.now(),
        title: 'Coachella After Party',
        description: 'ytosndcsnodciasincsiecpsemscoeckspeoceoweeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',), 
        
];