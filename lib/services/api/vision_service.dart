//Handles Vision related actions
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/http.dart';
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
      final newUrl = 'https://pov-visions.s3.us-east-2.amazonaws.com/';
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
}
