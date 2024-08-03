//Handles Event related functions

//  createEvent(String title, String description, List<int> hashtags, DateTime startTime)
// getEventsByCreator(int creatorPk)
// addOrRemoveFromRemindMe(int spectatorPk, int eventPk)
// getEventsBySubscription(int spectatorPk)
// deleteEvent(int pk)
// activateEventLiveStream(int visionPk)
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_integration_service.dart';

class EventService {
  final APIIntegrationService apiService;

  EventService(this.apiService);

  final String baseUrl = 'https://pov-a5977ac860ee.herokuapp.com';

  /// Creates a new event with the given details.
  Future<Map<String, dynamic>> createEvent(String title, String description, List<int> hashtags, DateTime startTime) async {
    try {
      final payload = {
        'title': title,
        'description': description,
        'interests': hashtags,
        'start_time': startTime.toIso8601String(),
      };
      final response = await http.post(
        Uri.parse('$baseUrl/events/events/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode(payload),
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'There was an error creating the event'};
    }
  }

  /// Retrieves events created by a specific creator.
  Future<Map<String, dynamic>> getEventsByCreator(int creatorPk) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/events/events-by-creator/$creatorPk/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'There was an error fetching events by creator'};
    }
  }

  /// Adds or removes an event from the "Remind Me" list for a spectator.
  Future<Map<String, dynamic>> addOrRemoveFromRemindMe(int spectatorPk, int eventPk) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/events/remind-me/$eventPk/$spectatorPk/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'There was an error updating the Remind Me list'};
    }
  }

  /// Retrieves events subscribed to by a spectator.
  Future<Map<String, dynamic>> getEventsBySubscription(int spectatorPk) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/events/events-from-subscriptions/$spectatorPk/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'There was an error fetching events by subscription'};
    }
  }

  /// Deletes an event by its primary key.
  Future<Map<String, dynamic>> deleteEvent(int pk) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/events/edit-delete-event/$pk/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'There was an error deleting the event'};
    }
  }

  /// Activates a live stream for an event by its vision primary key.
  Future<Map<String, dynamic>> activateEventLiveStream(int visionPk) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/events/activate-event-livestream/$visionPk/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'There was an error activating the live stream'};
    }
  }
}
