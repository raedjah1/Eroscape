import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/http.dart';
import 'package:pov/screens/spectator_screens/interactive_story_page.dart';
import 'package:pov/themes/constants.dart';
import '../../models/visions.dart';
import '../../models/poll.dart';
import 'api_integration_service.dart';

class VisionService {
  final APIIntegrationService apiService;
  final String baseUrl = '${apiBaseUrl}visions';

  VisionService(this.apiService);

  // URL: /create-vision/
  Future<Map<String, dynamic>> uploadVision(
      String videoPath,
      String thumbnailPath,
      String title,
      String description,
      List<int> hashtags,
      bool isHighlight,
      Function(double) onProgress) async {
    try {
      final payload = {
        'title': title,
        'description': description,
        'thumbnail':
            'https://res.cloudinary.com/pov/image/upload/v1667553173/defaultPic_s89yno.png',
        'interests': hashtags,
        'views': 0,
        'is_highlight': isHighlight,
      };
      final request = await http.post(
        Uri.parse('$baseUrl/create-vision/'),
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
      visionRequest.fields['x-amz-date'] =
          response['data']['fields']['x-amz-date'];
      visionRequest.fields['x-amz-credential'] =
          response['data']['fields']['x-amz-credential'];
      visionRequest.fields['x-amz-algorithm'] =
          response['data']['fields']['x-amz-algorithm'];
      visionRequest.fields['policy'] = response['data']['fields']['policy'];
      visionRequest.fields['x-amz-signature'] =
          response['data']['fields']['x-amz-signature'];
      final vision = await MultipartFile.fromPath('file', videoPath);

      visionRequest.files.add(vision);
      final streamedResponse = await visionRequest.send();

      // Implement progress tracking
      int totalBytes = vision.length;
      int bytesSent = 0;
      streamedResponse.stream.listen((List<int> chunk) {
        bytesSent += chunk.length;
        double progress = bytesSent / totalBytes;
        onProgress(progress);
      });

      var visionResponse = await http.Response.fromStream(streamedResponse);

      if (visionResponse.statusCode != 204) {
        return {
          'error': true,
          'message': 'There was an error uploading the vision. Please try again'
        };
      }
      return response;
    } catch (error) {
      return {'error': true, 'message': 'There was an error uploading visions'};
    }
  }

  // URL: /create-live-vision/
  Future<Map<String, dynamic>> createLiveVision(String title,
      String description, List<String> interests, String thumbnailPath) async {
    try {
      final request = http.MultipartRequest(
          "POST", Uri.parse('$baseUrl/create-live-vision/'));
      
      // Create a Map to hold all the fields
      Map<String, String> fields = {
        'title': title,
        'description': description,
        'interests': interests.join(','),
      };

      // Add all fields to the request at once
      request.fields.addAll(fields);

      if (thumbnailPath.isNotEmpty) {
        final thumbnailFile =
            await MultipartFile.fromPath('thumbnail', thumbnailPath);
        request.files.add(thumbnailFile);
      }

      request.headers['Authorization'] = 'Token ${apiService.token}';
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error creating live vision: $error'};
    }
  }

  // URL: /create-interactive-story/
  Future<Map<String, dynamic>> createInteractiveStory(
    String title,
    String description,
    List<String> hashtags,
    List<StoryNode> storyNodes,
  ) async {
    try {
      final request = http.MultipartRequest(
        "POST",
        Uri.parse('$baseUrl/create-interactive-story/'),
      );

      request.fields['title'] = title;
      request.fields['description'] = description;
      request.fields['hashtags'] = hashtags.join(',');

      // Convert StoryNodes to JSON
      List<Map<String, dynamic>> nodesJson = storyNodes.map((StoryNode node) {
        return {
          'video_url': node.videoUrl,
          'is_local_video': node.isLocalVideo,
          'question': node.question,
          'options': node.options.map((option) {
            return {
              'text': option.text,
              'video_url': option.videoUrl,
              'is_local_video': option.isLocalVideo,
            };
          }).toList(),
        };
      }).toList();

      request.fields['story_nodes'] = jsonEncode(nodesJson);

      request.headers['Authorization'] = 'Token ${apiService.token}';
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      
      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return {
          'error': true,
          'message': 'Error creating interactive story: ${response.body}',
        };
      }
    } catch (error) {
      return {
        'error': true,
        'message': 'Error creating interactive story: $error',
      };
    }
  }

  // URL: /upload-thumbnail/{vision_pk}/
  Future<Map<String, dynamic>> uploadThumbnail(
      String thumbnailPath, int visionPk) async {
    try {
      final request = http.MultipartRequest(
          "PUT", Uri.parse('$baseUrl/upload-thumbnail/$visionPk/'));
      final thumbnailFile =
          await MultipartFile.fromPath('thumbnail', thumbnailPath);
      request.files.add(thumbnailFile);
      request.headers['Authorization'] = 'Token ${apiService.token}';
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error uploading thumbnail: $error'};
    }
  }

  // URL: /vision-info/{vision_pk}/
  Future<Map<String, dynamic>> updateVisionInfo(Vision vision) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/vision-info/${vision.pk}/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode(vision.toJson()),
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error updating vision info: $error'};
    }
  }

  // URL: /vision-info/{vision_pk}/
  Future<Map<String, dynamic>> getVisionInfo(int visionPk) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/vision-info/$visionPk/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error getting vision info: $error'};
    }
  }

  // URL: /recommended-visions/
  Future<Map<String, dynamic>> getRecommendedVisions({int page = 1}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/recommended-visions/?page=$page'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      print('Error getting recommended visions: $error');
      return {'error': true, 'message': 'Error getting recommended visions'};
    }
  }

  // URL: /visions-by-creator/{pk}/
  Future<Map<String, dynamic>> getVisionsByCreator(int creatorId,
      {int page = 1}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/visions-by-creator/$creatorId/?page=$page'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      print('Error getting visions by creator: $error');
      return {'error': true, 'message': 'Error getting visions by creator'};
    }
  }

  // URL: /visions-by-interest/
  Future<Map<String, dynamic>> getVisionsByInterest(List<String> interests,
      {int page = 1}) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/visions-by-interest/?page=$page'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({'interests': interests}),
      );
      return jsonDecode(response.body);
    } catch (error) {
      print('Error getting visions by interest: $error');
      return {'error': true, 'message': 'Error getting visions by interest'};
    }
  }

  // URL: /like-dislike-vision/{pk}/
  Future<Map<String, dynamic>> likeOrDislikeVision(int visionPk) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/like-dislike-vision/$visionPk/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {
        'error': true,
        'message': 'Error liking/disliking vision: $error'
      };
    }
  }

  // URL: /subscriptions/
  Future<Map<String, dynamic>> getSubscriptionVisions({int page = 1}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/subscriptions/?page=$page'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      print('Error getting subscription visions: $error');
      return {'error': true, 'message': 'Error getting subscription visions'};
    }
  }

  // URL: /trending/
  Future<Map<String, dynamic>> getTrendingVisions({int page = 1}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/trending/?page=$page'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      print('Error getting trending visions: $error');
      return {'error': true, 'message': 'Error getting trending visions'};
    }
  }

  // URL: /watch-history/add/
  Future<bool> addToWatchHistory(int visionId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/watch-history/add/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({'vision_id': visionId}),
      );
      return response.statusCode == 200;
    } catch (error) {
      print('Error adding to watch history: $error');
      return false;
    }
  }

  // URL: /visions-by-creator/{pk}/{category}/
  Future<Map<String, dynamic>> getVisionsByCreatorCategory(
      int creatorId, String category,
      {int page = 1}) async {
    try {
      final response = await http.get(
        Uri.parse(
            '$baseUrl/visions-by-creator/$creatorId/$category/?page=$page'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      print('Error getting visions by creator category: $error');
      return {
        'error': true,
        'message': 'Error getting visions by creator category'
      };
    }
  }

  // URL: /end-live-vision/
  Future<bool> endLiveVision(int visionPk) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/end-live-vision/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
        body: jsonEncode({'vision_pk': visionPk}),
      );
      return response.statusCode == 200;
    } catch (error) {
      print('Error ending live vision: $error');
      return false;
    }
  }

  // URL: /comments/{comment_pk}/like/
  Future<bool> likeComment(int commentPk) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/comments/$commentPk/like/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return response.statusCode == 200;
    } catch (error) {
      print('Error liking comment: $error');
      return false;
    }
  }

  // URL: /comments/{comment_pk}/unlike/
  Future<bool> unlikeComment(int commentPk) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/comments/$commentPk/unlike/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return response.statusCode == 200;
    } catch (error) {
      print('Error unliking comment: $error');
      return false;
    }
  }

  // URL: /search/
  Future<Map<String, dynamic>> searchVisions(String query,
      {String? interest, int page = 1}) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/search/?page=$page'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({
          'search_text': query,
          if (interest != null) 'interest': interest,
        }),
      );
      return jsonDecode(response.body);
    } catch (error) {
      print('Error searching visions: $error');
      return {'error': true, 'message': 'Error searching visions'};
    }
  }

  // URL: /{vision_id}/comments/
  Future<Map<String, dynamic>> getVisionComments(int visionId,
      {int page = 1}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/$visionId/comments/?page=$page'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      print('Error getting vision comments: $error');
      return {'error': true, 'message': 'Error getting vision comments'};
    }
  }

  // URL: /comment-replies/{comment_id}/
  Future<Map<String, dynamic>> getCommentReplies(int commentId,
      {int page = 1}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/comment-replies/$commentId/?page=$page'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      print('Error getting comment replies: $error');
      return {'error': true, 'message': 'Error getting comment replies'};
    }
  }

  // URL: /create-poll/
  Future<Poll?> createPoll(
      int visionId, String question, List<String> options) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/create-poll/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({
          'vision_id': visionId,
          'question': question,
          'options': options,
        }),
      );
      if (response.statusCode == 201) {
        return Poll.fromJson(jsonDecode(response.body));
      }
      return null;
    } catch (error) {
      print('Error getting comment replies: $error');
      return null;
    }
  }

  // URL: /poll-details/{poll_id}/
  Future<Poll?> getPollDetails(int pollId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/poll-details/$pollId/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      if (response.statusCode == 200) {
        return Poll.fromJson(jsonDecode(response.body));
      }
      return null;
    } catch (error) {
      print('Error getting poll details: $error');
      return null;
    }
  }

  // URL: /submit-poll-vote/
  Future<bool> submitPollVote(int pollItemId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/submit-poll-vote/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({'poll_item_id': pollItemId}),
      );
      return response.statusCode == 201;
    } catch (error) {
      print('Error submitting poll vote: $error');
      return false;
    }
  }

  Future<Map<String, dynamic>> uploadVisionFromGoogleDrive(
      String title,
      String description,
      List<String> hashtags,
      String thumbnailPath,
      Map<String, dynamic> googleDriveFileInfo, bool isHighlight,
      Function(double) onProgress) async {
    try {
      final payload = {
        'title': title,
        'description': description,
        'thumbnail':
            'https://res.cloudinary.com/pov/image/upload/v1667553173/defaultPic_s89yno.png',
        'interests': hashtags,
        'views': 0,
        'google_drive_file_id': googleDriveFileInfo['id'],
        'google_drive_access_token': googleDriveFileInfo['accessToken'],
      };

      final request = await http.post(
        Uri.parse('$baseUrl/create-vision-from-google-drive/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode(payload),
      );

      return jsonDecode(request.body);
    } catch (error) {
      return {
        'error': true,
        'message': 'Error uploading vision from Google Drive: $error'
      };
    }
  }

  Future<Map<String, dynamic>> createLiveVisionFromGoogleDrive(
      String title,
      String description,
      List<String> interests,
      String thumbnailPath,
      Map<String, dynamic> googleDriveFileInfo) async {
    try {
      final request = http.MultipartRequest(
          "POST", Uri.parse('$baseUrl/create-live-vision-from-google-drive/'));

      request.fields['title'] = title;
      request.fields['description'] = description;
      request.fields['interests'] = interests.join(',');
      request.fields['google_drive_file_id'] = googleDriveFileInfo['id'];
      request.fields['google_drive_access_token'] =
          googleDriveFileInfo['accessToken'];

      if (thumbnailPath.isNotEmpty) {
        final thumbnailFile =
            await MultipartFile.fromPath('thumbnail', thumbnailPath);
        request.files.add(thumbnailFile);
      }

      request.headers['Authorization'] = 'Token ${apiService.token}';
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      return jsonDecode(response.body);
    } catch (error) {
      return {
        'error': true,
        'message': 'Error creating live vision from Google Drive: $error'
      };
    }
  }
}
