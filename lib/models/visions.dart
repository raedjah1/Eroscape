import 'package:pov/models/user.dart';

class Vision {
  int pk;
  String title;
  String thumbnail;
  int views;
  String url;

  int likes;
  Creator? creator;
  String? description;
  DateTime? created_at;
  bool? live;
  String? aspectRatio;
  //DateTime updated_at;

  Vision({required this.pk, required this.title, required this.thumbnail, required this.views, required this.url, this.likes = 0, this.creator, this.description, this.created_at, this.live = false, this.aspectRatio}); 

  factory Vision.fromJson(Map<String, dynamic> response){
    return Vision(
      pk: response['pk'],
      title: response['title'], 
      thumbnail: response['thumbnail'], 
      views: response['views'], 
      likes: response['likes'], 
      url: (response['url'] == null)? '' : response['url'],
      description: response['description'],
      live: response['live'],
      aspectRatio: response['aspectRatio'],
      creator: Creator.fromJsonWithoutStats(response['creator']),
      created_at: DateTime.parse(response['created_at'])
    );
  }
}

Vision genericVision = Vision(pk: 0, title: 'Find Peace With Me POV', thumbnail: 'assets/images/Vader.jpg', views: 100, url: '');
List <Vision> visions = List<Vision>.generate(10, (index) => genericVision);