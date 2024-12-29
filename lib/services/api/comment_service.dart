//Handles commment related

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:pov/themes/constants.dart';
import 'api_integration_service.dart';

class CommentService {
  final APIIntegrationService apiService;

  CommentService(this.apiService);

  final String baseUrl = apiBaseUrl;

  Future<Map<String, dynamic>> postComment(int visionId, String text, [int? initialComment, String? replyUser]) async {
    try {
      var payload = {
        'text': text,
        'vision': visionId,
        'likes': 0,
      };
      final response = await http.post(
        Uri.parse('$baseUrl/visions/comment/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode(payload),
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'There was an error'};
    }
  }

  Future<Map<String, dynamic>> getComments(int visionId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/visions/$visionId/comments/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'There was an error'};
    }
  }

  Future<Map<String, dynamic>> getReplies(int commentId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/visions/comment-replies/$commentId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'There was an error'};
    }
  }

  Future<Map<String, dynamic>> deleteComment(int commentId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/visions/comments/$commentId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'There was an error'};
    }
  }

  Future<Map<String, dynamic>> likeComment(int commentId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/visions/comments/$commentId/like/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'There was an error'};
    }
  }

  Future<Map<String, dynamic>> unlikeComment(int commentId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/visions/comments/$commentId/unlike/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'There was an error'};
    }
  }
}
