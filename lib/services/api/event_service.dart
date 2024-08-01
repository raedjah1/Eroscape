//Handles Event related functions

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_integration_service.dart';

class EventService {
  final APIIntegrationService apiService;

  EventService(this.apiService);

  final String baseUrl = 'https://pov-a5977ac860ee.herokuapp.com';

  Future<Map<String, dynamic>> createEvent(String title, String description, List<int> hashtags, DateTime startTime) async {
    try {
      final payload = {
        'title': title,
        'description': description,
        'interests': hashtags,
        'start_time': startTime.toIso8601String(),
      };
      final request = await http.post(
        Uri.parse('$baseUrl/events/events/'),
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

  Future<Map<String, dynamic>> getEventsByCreator(int creatorPk) async {
    try {
      final request = await http.get(
        Uri.parse('$baseUrl/events/events-by-creator/$creatorPk/'),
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

  Future<Map<String, dynamic>> addOrRemoveFromRemindMe(int spectatorPk, int eventPk) async {
    try {
      final request = await http.post(
        Uri.parse('$baseUrl/events/remind-me/$eventPk/$spectatorPk/'),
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

  Future<Map<String, dynamic>> getEventsBySubscription(int spectatorPk) async {
    try {
      final request = await http.get(
        Uri.parse('$baseUrl/events/events-from-subscriptions/$spectatorPk/'),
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
}
