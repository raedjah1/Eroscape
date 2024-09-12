import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:pov/themes/constants.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_integration_service.dart';

class EventService {
  final APIIntegrationService apiService;
  EventService(this.apiService);
  final String baseUrl = '${apiBaseUrl}events';

  Future<Map<String, dynamic>> getEvents() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/events/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error fetching events: $error'};
    }
  }

  Future<Map<String, dynamic>> createEvent(String title, String description, List<String> interests, DateTime startTime, String thumbnailPath, List<String> invitedCreatorIds) async {
    try {
      var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/events/'));
      request.headers['Authorization'] = 'Token ${apiService.token}';
      request.fields['title'] = title;
      request.fields['description'] = description;
      request.fields['interests'] = interests.join(',');
      request.fields['start_time'] = startTime.toIso8601String();
      request.fields['invited_creator_ids'] = invitedCreatorIds.join(',');
      request.files.add(await http.MultipartFile.fromPath('thumbnail', thumbnailPath));

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error creating event: $error'};
    }
  }

  Future<Map<String, dynamic>> editEvent(int eventId, Map<String, dynamic> updatedData) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/edit-delete-event/$eventId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode(updatedData),
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error editing event: $error'};
    }
  }

  Future<Map<String, dynamic>> deleteEvent(int eventId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/edit-delete-event/$eventId/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error deleting event: $error'};
    }
  }

  Future<Map<String, dynamic>> activateEventLivestream(int eventId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/activate-event-livestream/$eventId/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error activating event livestream: $error'};
    }
  }

  Future<Map<String, dynamic>> getEventsByCreator(int creatorId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/events-by-creator/$creatorId/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error fetching events by creator: $error'};
    }
  }

  Future<Map<String, dynamic>> getUpcomingEventsByInterests(List<String> interests) async {
    try {
      final queryParams = interests.map((interest) => 'interests=$interest').join('&');
      final response = await http.get(
        Uri.parse('$baseUrl/upcoming-events-by-interests/?$queryParams'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error fetching upcoming events by interests: $error'};
    }
  }

  Future<Map<String, dynamic>> addOrRemoveFromRemindMe(int eventId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/remind-me/$eventId/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error updating remind me list: $error'};
    }
  }

  Future<Map<String, dynamic>> getEventsFromSubscriptions() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/events-from-subscriptions/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error fetching events from subscriptions: $error'};
    }
  }

  Future<Map<String, dynamic>> getRecommendedEvents({int cacheDurationMinutes = 30}) async {
    try {
      // Retrieve the SharedPreferences instance
      final prefs = await SharedPreferences.getInstance();

      // Fetch the token from SharedPreferences
      final token = prefs.getString('auth_token') ?? '';
      if (token.isEmpty) {
        return {'error': true, 'message': 'Token is missing'};
      }

      // Check if cached data exists and is still valid
      final cachedData = prefs.getString('recommended_events_cache');
      final cachedTimestamp = prefs.getInt('recommended_events_cache_timestamp') ?? 0;
      final currentTime = DateTime.now().millisecondsSinceEpoch;
      final cacheExpiry = cacheDurationMinutes * 60 * 1000;

      if (cachedData != null && (currentTime - cachedTimestamp) < cacheExpiry) {
        print('Returning cached recommended events');
        return jsonDecode(cachedData);
      }

      // If cache is expired or doesn't exist, fetch from the API
      final response = await http.get(
        Uri.parse('$baseUrl/recommended/'),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
      );

      print('Request headers: ${response.request?.headers}');
      print('Response status code: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        // Cache the response
        prefs.setString('recommended_events_cache', response.body);
        prefs.setInt('recommended_events_cache_timestamp', currentTime);

        return jsonDecode(response.body);
      } else {
        return {
          'error': true,
          'message': 'Failed to fetch recommended events. Status code: ${response.statusCode}, Message: ${response.body}',
        };
      }
    } catch (error) {
      return {'error': true, 'message': 'Error fetching recommended events: $error'};
    }
  }

  Future<Map<String, dynamic>> getUpcomingEvents() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/upcoming/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error fetching upcoming events: $error'};
    }
  }
}