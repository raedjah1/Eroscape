//Handles Vision related actions


//uploadVision: Uploads a vision video to the server.
// updateVisionInfo: Updates vision information.
// uploadThumbnail: Uploads a thumbnail for a vision.
// getVisions: Fetches recommended visions.
// getVisionsFromSubs: Fetches visions from subscriptions.
// getCreatorAccount: Fetches the creator's account information.
// likeVision: Likes or dislikes a vision.
// getVisionsByCreator: Fetches visions by a specific creator.
// getVisionsByInterests: Fetches visions based on interests.
// getWatchLaterList: Fetches the watch later list.
// addToWatchlater: Adds a vision to the watch later list.
// removeFromWatchlater: Removes a vision from the watch later list.
// deleteVision: Deletes a vision by its primary key.
// getVisionById: Retrieves a vision by its primary key.
// activateEventLiveStream: Activates a live stream for an event associated with a vision.
// getWatchHistory: Retrieves the user's watch history.
// createLiveStreamVision: Creates a live stream vision

// Handles Vision related actions
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/http.dart';
import '../../models/hashtag.dart';
import '../../models/visions.dart';
import 'api_integration_service.dart';

class VisionService {
  final APIIntegrationService apiService;

  VisionService(this.apiService);

  final String baseUrl = 'https://pov-a5977ac860ee.herokuapp.com';

  Future<Map<String, dynamic>> uploadVision(String videoPath, String thumbnailPath, String title, String description, List<int> hashtags, [bool is_highlight = false]) async {
    try {
      final payload = {
        'title': title,
        'description': description,
        'thumbnail': 'https://res.cloudinary.com/pov/image/upload/v1667553173/defaultPic_s89yno.png',
        'interests': hashtags,
        'views': 0,
        'is_highlight': is_highlight,
      };
      final request = await http.post(
        Uri.parse('$baseUrl/videos/create-vision/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode(payload),
      );
      final Map<String, dynamic> response = jsonDecode(request.body);
      if (response.containsKey('error')) {
        return response;
      }
      const newUrl = 'https://pov-visions.s3.us-east-2.amazonaws.com/';
      final visionRequest = http.MultipartRequest("POST", Uri.parse(newUrl));

      visionRequest.fields['acl'] = response['data']['fields']['acl'];
      visionRequest.fields['key'] = response['data']['fields']['key'];
      visionRequest.fields['x-amz-date'] = response['data']['fields']['x-amz-date'];
      visionRequest.fields['x-amz-credential'] = response['data']['fields']['x-amz-credential'];
      visionRequest.fields['x-amz-algorithm'] = response['data']['fields']['x-amz-algorithm'];
      visionRequest.fields['policy'] = response['data']['fields']['policy'];
      visionRequest.fields['x-amz-signature'] = response['data']['fields']['x-amz-signature'];
      final vision = await MultipartFile.fromPath('file', videoPath);

      visionRequest.files.add(vision);
      final streamedResponse = await visionRequest.send();
      var visionResponse = await http.Response.fromStream(streamedResponse);

      if (visionResponse.statusCode != 204) {
        return {'error': true, 'message': 'There was an error uploading the vision. Please try again'};
      }
      return response;
    } catch (error) {
      return {'error': true, 'message': 'There was an error uploading visions'};
    }
  }

  Future<Map<String, dynamic>> updateVisionInfo(Vision vision) async {
    try {
      final payload = {
        'title': vision.title,
        'description': vision.description,
        'thumbnail': vision.thumbnail,
        'interests': [1],
        'views': vision.views,
      };
      final request = await http.put(
        Uri.parse('$baseUrl/videos/vision-info/${vision.pk}/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode(payload),
      );
      final Map<String, dynamic> response = jsonDecode(request.body);
      return response;
    } catch (error) {
      return {'error': true, 'message': 'There was an error updating vision'};
    }
  }

  Future<Map<String, dynamic>> uploadThumbnail(String thumbnailPath, int pk) async {
    try {
      final request = http.MultipartRequest("PUT", Uri.parse('$baseUrl/videos/upload-thumbnail/$pk/'));
      final visionThumbnail = await MultipartFile.fromPath('_thumbnail', thumbnailPath);
      request.files.add(visionThumbnail);
      request.headers.addAll({'Authorization': 'Token ${apiService.token}'});
      final streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'There was an error uploading visions'};
    }
  }

  Future<Map<String, dynamic>> getVisions(int page) async {
    try {
      final request = await http.get(
        Uri.parse('$baseUrl/videos/recommended-visions/?page=$page'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
        },
      );
      final Map<String, dynamic> response = jsonDecode(request.body);
      if (request.statusCode != 200) {
        return {'error': true, 'message': 'There was an error!'};
      }
      return response;
    } catch (e) {
      return {'error': true, 'message': 'There was an error!'};
    }
  }

  Future<Map<String, dynamic>> getVisionsFromSubs(int page) async {
    try {
      final request = await http.get(
        Uri.parse('$baseUrl/videos/visions-from-subs/?page=$page'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
        },
      );
      final Map<String, dynamic> response = jsonDecode(request.body);
      if (request.statusCode != 200) {
        return {'error': true, 'message': 'There was an error!'};
      }
      return response;
    } catch (e) {
      return {'error': true, 'message': 'There was an error!'};
    }
  }

  Future<Map<String, dynamic>> getCreatorAccount() async {
    try {
      final request = await http.get(
        Uri.parse('$baseUrl/users/creator-account/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
        },
      );
      final Map<String, dynamic> response = jsonDecode(request.body);
      if (!response.containsKey('error')) {
        // Assuming 'creator' is defined somewhere in your service or state management
        // creator = Creator.fromJson(response);
      }
      return response;
    } catch (error) {
      return {'error': true, 'message': 'There was an error'};
    }
  }

  Future<Map<String, dynamic>> likeVision(int pk) async {
    try {
      final request = await http.post(
        Uri.parse('$baseUrl/videos/like-dislike-vision/$pk/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
        },
      );
      final response = jsonDecode(request.body);
      return response;
    } catch (error) {
      return {'error': true, 'message': 'There was an error'};
    }
  }

  Future<Map<String, dynamic>> getVisionsByCreator(int pk, int page) async {
    try {
      final request = await http.get(
        Uri.parse('$baseUrl/videos/visions-by-creator/$pk/?page=$page'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
        },
      );
      final response = jsonDecode(request.body);
      return response;
    } catch (error) {
      return {'error': true, 'message': 'There was an error'};
    }
  }

  Future<Map<String, dynamic>> getVisionsByInterests(List<HashTag> interests, int page) async {
    final List<String> interestNames = interests.map((interest) => interest.name).toList();
    final payload = {'interests': interestNames};
    try {
      final request = await http.post(
        Uri.parse('$baseUrl/videos/visions-by-interest/?page=$page'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode(payload),
      );
      final response = jsonDecode(request.body);
      return response;
    } catch (error) {
      return {'error': true, 'message': 'There was an error'};
    }
  }

  Future<Map<String, dynamic>> getWatchLaterList() async {
    try {
      final request = await http.get(
        Uri.parse('$baseUrl/videos/watch_later/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      final Map<String, dynamic> response = jsonDecode(request.body);
      return response;
    } catch (error) {
      return {'error': true, 'message': 'There was an error'};
    }
  }

  Future<Map<String, dynamic>> addToWatchlater(int visionId) async {
    try {
      final request = await http.post(
        Uri.parse('$baseUrl/videos/watch_later/$visionId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      final Map<String, dynamic> response = jsonDecode(request.body);
      return response;
    } catch (error) {
      return {'error': true, 'message': 'There was an error'};
    }
  }

  Future<Map<String, dynamic>> removeFromWatchlater(int visionId) async {
    try {
      final request = await http.post(
        Uri.parse('$baseUrl/videos/watch_later/remove/$visionId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      final Map<String, dynamic> response = jsonDecode(request.body);
      return response;
    } catch (error) {
      return {'error': true, 'message': 'There was an error'};
    }
  }

  Future<Map<String, dynamic>> postComment(int visionId, String text, [int? initialComment, String? replyUser]) async {
    try {
      final payload = {
        'text': text,
        'vision': visionId,
        'likes': 0,
        //'initial_comment': initialComment,
        //'reply_user': replyUser
      };
      final request = await http.post(
        Uri.parse('$baseUrl/videos/comment/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode(payload),
      );
      final Map<String, dynamic> response = jsonDecode(request.body);
      return response;
    } catch (error) {
      return {'error': true, 'message': 'There was an error'};
    }
  }

  Future<Map<String, dynamic>> getComments(int visionId) async {
    try {
      final request = await http.get(
        Uri.parse('$baseUrl/videos/comment/$visionId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      final Map<String, dynamic> response = jsonDecode(request.body);
      return response;
    } catch (error) {
      return {'error': true, 'message': 'There was an error'};
    }
  }

  Future<Map<String, dynamic>> searchVisions(String text) async {
    try {
      final request = await http.get(
        Uri.parse('$baseUrl/vision/search/?search=$text'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      final Map<String, dynamic> response = jsonDecode(request.body);
      return response;
    } catch (error) {
      print(error);
      return {'error': true, 'message': 'There was an error'};
    }
  }

  Future<Map<String, dynamic>> deleteVision(int visionPk) async {
    try {
      final request = await http.delete(
        Uri.parse('$baseUrl/vision/delete/$visionPk/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      final Map<String, dynamic> response = jsonDecode(request.body);
      return response;
    } catch (error) {
      print(error);
      return {'error': true, 'message': 'There was an error'};
    }
  }

  Future<Map<String, dynamic>> getVisionById(int visionPk) async {
    try {
      final request = await http.get(
        Uri.parse('$baseUrl/videos/vision-info/$visionPk/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      final Map<String, dynamic> response = jsonDecode(request.body);
      return response;
    } catch (error) {
      print(error);
      return {'error': true, 'message': 'There was an error'};
    }
  }

  Future<Map<String, dynamic>> activateEventLiveStream(int visionPk) async {
    try {
      final request = await http.post(
        Uri.parse('$baseUrl/events/activate-event-livestream/$visionPk/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      final Map<String, dynamic> response = jsonDecode(request.body);
      return response;
    } catch (error) {
      print(error);
      return {'error': true, 'message': 'There was an error'};
    }
  }

  Future<Map<String, dynamic>> getWatchHistory() async {
    try {
      final request = await http.get(
        Uri.parse('$baseUrl/videos/history/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      final Map<String, dynamic> response = jsonDecode(request.body);
      final List<Vision> visions = [];
      for (var vision in response['data']) {
        visions.add(Vision.fromJson(vision));
      }
      return {'data': visions};
    } catch (error) {
      print(error);
      return {'error': true, 'message': 'There was an error'};
    }
  }

  Future<Map<String, dynamic>> createLiveStreamVision(String title, String description, List<int> hashtags) async {
    try {
      final payload = {
        'title': title,
        'description': description,
        'thumbnail': 'thumbnail',
        'interests': hashtags,
        'views': 0,
        'live': true,
      };
      final request = await http.post(
        Uri.parse('$baseUrl/visions/live/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode(payload),
      );
      final Map<String, dynamic> response = jsonDecode(request.body);
      print(response);
      return response;
    } catch (error) {
      print(error);
      return {'error': true, 'message': 'There was an error creating the livestream vision'};
    }
  }
}
