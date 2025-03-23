//Handles commment related

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:pov/themes/constants.dart';
import 'api_integration_service.dart';
import 'package:pov/utils/input_sanitizer.dart';

class CommentService {
  final APIIntegrationService apiService;

  CommentService(this.apiService);

  final String baseUrl = apiBaseUrl;

  Future<Map<String, dynamic>> postComment(int visionId, String text) async {
    try {
      final sanitizedText = InputSanitizer.sanitizeText(text) ?? text;
      final response = await http.post(
        Uri.parse(baseUrl + 'visions/create-comment/$visionId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
          'Accept': 'application/json; charset=UTF-8',
          'Accept-Charset': 'UTF-8',
        },
        body: jsonEncode({
          'text': sanitizedText,
        }),
      );
      
      if (response.statusCode == 201) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      } else {
        return {'error': true, 'message': 'Failed to create comment'};
      }
    } catch (error) {
      return {'error': true, 'message': error.toString()};
    }
  }

  Future<Map<String, dynamic>> postReply(int commentId, String text) async {
    try {
      final sanitizedText = InputSanitizer.sanitizeText(text) ?? text;
      final response = await http.post(
        Uri.parse(baseUrl + 'visions/create-comment-reply/$commentId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
          'Accept': 'application/json; charset=UTF-8',
          'Accept-Charset': 'UTF-8',
        },
        body: jsonEncode({
          'text': sanitizedText,
        }),
      );
      
      if (response.statusCode == 201) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      } else {
        return {'error': true, 'message': 'Failed to create reply'};
      }
    } catch (error) {
      return {'error': true, 'message': error.toString()};
    }
  }

  Future<Map<String, dynamic>> getComments(int visionId, {String? nextPageUrl}) async {
    try {
      final Uri uri = nextPageUrl != null 
          ? Uri.parse(nextPageUrl) 
          : Uri.parse('$baseUrl/visions/$visionId/comments/');
          
      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
          'Accept': 'application/json; charset=UTF-8',
          'Accept-Charset': 'UTF-8',
        },
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return {
          'data': data['data'],
          'next': data['next'],
          'previous': data['previous'],
          'count': data['count'],
        };
      } else {
        return {'error': true, 'message': 'Failed to fetch comments'};
      }
    } catch (error) {
      return {'error': true, 'message': error.toString()};
    }
  }

  Future<Map<String, dynamic>> getReplies(int commentId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/visions/comment-replies/$commentId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
          'Accept': 'application/json; charset=UTF-8',
          'Accept-Charset': 'UTF-8',
        },
      );
      return jsonDecode(utf8.decode(response.bodyBytes));
    } catch (error) {
      return {'error': true, 'message': error.toString()};
    }
  }

  Future<Map<String, dynamic>> getCommentRepliesPaginated(int commentId, {String? nextPageUrl}) async {
    try {
      final Uri uri = nextPageUrl != null 
          ? Uri.parse(nextPageUrl) 
          : Uri.parse('$baseUrl/visions/comment-replies/$commentId/');
          
      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
          'Accept': 'application/json; charset=UTF-8',
          'Accept-Charset': 'UTF-8',
        },
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return {
          'data': data['data'],
          'next': data['next'],
          'previous': data['previous'],
          'count': data['count'],
        };
      } else {
        return {'error': true, 'message': 'Failed to fetch replies'};
      }
    } catch (error) {
      return {'error': true, 'message': error.toString()};
    }
  }

  Future<Map<String, dynamic>> likeComment(int commentId) async {
    try {
      final response = await http.post(
        Uri.parse(baseUrl + 'visions/comments/$commentId/like/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
          'Accept': 'application/json; charset=UTF-8',
          'Accept-Charset': 'UTF-8',
        },
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      } else {
        return {'error': true, 'message': 'Failed to like comment'};
      }
    } catch (error) {
      return {'error': true, 'message': error.toString()};
    }
  }

  Future<Map<String, dynamic>> unlikeComment(int commentId) async {
    try {
      final response = await http.post(
        Uri.parse(baseUrl + 'visions/comments/$commentId/unlike/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
          'Accept': 'application/json; charset=UTF-8',
          'Accept-Charset': 'UTF-8',
        },
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      } else {
        return {'error': true, 'message': 'Failed to unlike comment'};
      }
    } catch (error) {
      return {'error': true, 'message': error.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteComment(int commentId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/visions/comments/$commentId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
          'Accept': 'application/json; charset=UTF-8',
          'Accept-Charset': 'UTF-8',
        },
      );
      return jsonDecode(utf8.decode(response.bodyBytes));
    } catch (error) {
      return {'error': true, 'message': error.toString()};
    }
  }

  Future<Map<String, dynamic>> editComment(int commentId, String text) async {
    try {
      final sanitizedText = InputSanitizer.sanitizeText(text) ?? text;
      final response = await http.patch(
        Uri.parse('$baseUrl/visions/comments/$commentId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
          'Accept': 'application/json; charset=UTF-8',
          'Accept-Charset': 'UTF-8',
        },
        body: jsonEncode({
          'text': sanitizedText,
        }),
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      } else {
        return {'error': true, 'message': 'Failed to edit comment'};
      }
    } catch (error) {
      return {'error': true, 'message': error.toString()};
    }
  }
}
