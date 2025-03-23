import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:pov/themes/constants.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pov/services/cloudinary_service.dart';
import 'api_integration_service.dart';
import 'package:pov/utils/input_sanitizer.dart';
import 'dart:async';
import 'package:logging/logging.dart';

class EventService {
  final APIIntegrationService apiService;
  EventService(this.apiService);
  final String baseUrl = '${apiBaseUrl}events';
  final _logger = Logger('EventService');
  
  // DNS check cache
  static bool? _lastDnsCheckResult;
  static DateTime? _lastDnsCheckTime;
  static int _consecutiveFailures = 0;
  static DateTime? _lastErrorLogTime;
  
  // Check if we can resolve the API hostname before making requests
  Future<bool> _canResolveHost() async {
    // Cache DNS check results for 30 seconds to avoid excessive lookups
    final now = DateTime.now();
    if (_lastDnsCheckResult != null && _lastDnsCheckTime != null) {
      final diff = now.difference(_lastDnsCheckTime!);
      if (diff.inSeconds < 30) {
        _logger.fine('Using cached DNS resolution result: $_lastDnsCheckResult');
        return _lastDnsCheckResult!;
      }
    }
    
    try {
      // Extract hostname from the API URL
      final uri = Uri.parse(apiBaseUrl);
      _logger.info('Attempting to resolve host: ${uri.host}');
      final lookup = await InternetAddress.lookup(uri.host);
      
      // If we get here, DNS resolution succeeded
      _lastDnsCheckResult = lookup.isNotEmpty;
      _lastDnsCheckTime = now;
      
      if (_lastDnsCheckResult!) {
        // Reset consecutive failures on successful DNS resolution
        _consecutiveFailures = 0;
        _logger.info('Host lookup succeeded for ${uri.host}: ${lookup.first.address}');
      }
      
      return _lastDnsCheckResult!;
    } catch (e) {
      _logger.warning('DNS resolution failed: $e');
      _lastDnsCheckResult = false;
      _lastDnsCheckTime = now;
      
      // Increment consecutive failures
      _consecutiveFailures++;
      
      // Log with throttling to avoid spamming logs
      final shouldLog = _lastErrorLogTime == null || 
                        now.difference(_lastErrorLogTime!).inMinutes >= 2;
      
      if (shouldLog) {
        _logger.warning('Failed to resolve API host: $_consecutiveFailures consecutive failures');
        _lastErrorLogTime = now;
      }
      
      return false;
    }
  }

  // Helper method to create a DNS resolution error response
  Map<String, dynamic> _createDnsErrorResponse() {
    return {
      'error': true,
      'networkError': true,
      'dnsError': true,
      'message': 'Network error: Unable to connect to the server. Please check your internet connection.'
    };
  }

  Future<Map<String, dynamic>> getEvents() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/events/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
          'Accept': 'application/json; charset=UTF-8',
          'Accept-Charset': 'UTF-8',
        },
      );
      return jsonDecode(utf8.decode(response.bodyBytes));
    } catch (error) {
      return {'error': true, 'message': 'Error fetching events: $error'};
    }
  }

  Future<Map<String, dynamic>> createEvent(
      String title,
      String description,
      List<String> interests,
      DateTime startTime,
      String thumbnailPath,
      List<String> invitedCreatorIds,
      String cameraType,
      String quality,
      String stereoMapping,
      String aspectRatio) async {
    try {
      // Validate thumbnail file exists
      final thumbnailFile = File(thumbnailPath);
      if (!await thumbnailFile.exists()) {
        return {'error': true, 'message': 'Thumbnail file not found'};
      }

      // Check file size (limit to 10MB)
      final fileSize = await thumbnailFile.length();
      if (fileSize > 10 * 1024 * 1024) {
        return {'error': true, 'message': 'Thumbnail file size exceeds 10MB'};
      }

      var request =
          http.MultipartRequest('POST', Uri.parse('$baseUrl/events/'));
      request.headers['Authorization'] = 'Token ${apiService.token}';

      // BEGIN createEvent sanitization
      final sanitizedTitle = InputSanitizer.sanitizeText(title) ?? title;
      final sanitizedDescription = InputSanitizer.sanitizeText(description) ?? description;
      final sanitizedInterests = interests.map((i) => InputSanitizer.sanitizeHashtag(i) ?? i).toList();
      // END createEvent sanitization

      // Add text fields
      request.fields['title'] = sanitizedTitle;
      request.fields['description'] = sanitizedDescription;
      request.fields['interests'] = sanitizedInterests.join(',');
      request.fields['start_time'] = startTime.toUtc().toIso8601String();
      request.fields['invited_creator_ids'] = invitedCreatorIds.join(',');
      request.fields['camera_type'] = cameraType;
      request.fields['quality'] = quality;
      request.fields['stereo_mapping'] = stereoMapping;
      request.fields['aspect_ratio'] = aspectRatio;

      // Add thumbnail file
      final thumbnailMultipartFile = await http.MultipartFile.fromPath(
          'thumbnail', thumbnailPath,
          filename: thumbnailPath.split('/').last);
      request.files.add(thumbnailMultipartFile);

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 201 || response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'error': true,
          'message': 'Server error: ${response.statusCode}\n${response.body}',
        };
      }
    } catch (error) {
      return {'error': true, 'message': 'Error creating event: $error'};
    }
  }

  Future<Map<String, dynamic>> editEvent(
      int eventId, Map<String, dynamic> updatedData) async {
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

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'error': true,
          'message': 'Failed to delete event: ${response.statusCode}',
        };
      }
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
      return {
        'error': true,
        'message': 'Error activating event livestream: $error'
      };
    }
  }

  Future<Map<String, dynamic>> searchEvents(String query) async {
    try {
      // BEGIN searchEvents sanitization
      final sanitizedQuery = InputSanitizer.sanitizeText(query) ?? query;
      // END searchEvents sanitization

      final response = await http.post(
        Uri.parse('$baseUrl/search/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'search_text': sanitizedQuery}),
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error searching events: $error'};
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
      return {
        'error': true,
        'message': 'Error fetching events by creator: $error'
      };
    }
  }

  Future<Map<String, dynamic>> getUpcomingEventsByInterests(
      List<String> interests) async {
    try {
      final queryParams =
          interests.map((interest) => 'interests=$interest').join('&');
      final response = await http.get(
        Uri.parse('$baseUrl/upcoming-events-by-interests/?$queryParams'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {
        'error': true,
        'message': 'Error fetching upcoming events by interests: $error'
      };
    }
  }

  Future<Map<String, dynamic>> addOrRemoveFromRemindMe(int eventId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/remind-me-toggle/$eventId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
          'Accept': 'application/json; charset=UTF-8',
          'Accept-Charset': 'UTF-8',
        },
      );
      return jsonDecode(utf8.decode(response.bodyBytes));
    } catch (error) {
      return {'error': true, 'message': 'Error updating reminder status: $error'};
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
      return {
        'error': true,
        'message': 'Error fetching events from subscriptions: $error'
      };
    }
  }

  Future<Map<String, dynamic>> getRecommendedEvents({
    int page = 1,
    String? interest,
    int cacheDurationMinutes = 30,
  }) async {
    // First check DNS resolution
    if (!await _canResolveHost()) {
      _logger.warning('DNS resolution failed for recommended events API call');
      return _createDnsErrorResponse();
    }
  
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ?? '';

      if (token.isEmpty) {
        return {'error': true, 'message': 'Token is missing'};
      }

      final queryParams = {
        'page': page.toString(),
        if (interest != null) 'interest': interest,
      };

      final response = await http.get(
        Uri.parse('$baseUrl/recommended-events/')
            .replace(queryParameters: queryParams),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json; charset=UTF-8',
          'Accept': 'application/json; charset=UTF-8',
          'Accept-Charset': 'UTF-8',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      } else {
        return {
          'error': true,
          'networkError': false,
          'message': 'Failed to fetch recommended events: Status ${response.statusCode}',
        };
      }
    } catch (error) {
      // Check if this is a socket exception (network error)
      final isNetworkError = error is SocketException || 
                            error.toString().contains('SocketException') ||
                            error.toString().contains('network');
                            
      return {
        'error': true,
        'networkError': isNetworkError,
        'message': 'Error fetching recommended events: $error'
      };
    }
  }

  Future<Map<String, dynamic>> getUpcomingEvents({
    int page = 1,
    String? interest,
  }) async {
    // First check DNS resolution
    if (!await _canResolveHost()) {
      _logger.warning('DNS resolution failed for upcoming events API call');
      return _createDnsErrorResponse();
    }
  
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ?? '';

      if (token.isEmpty) {
        return {'error': true, 'message': 'Token is missing'};
      }

      final queryParams = {
        'page': page.toString(),
        if (interest != null) 'interest': interest,
      };

      final response = await http.get(
        Uri.parse('$baseUrl/upcoming/').replace(queryParameters: queryParams),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'error': true,
          'networkError': false,
          'message': 'Failed to fetch upcoming events: Status ${response.statusCode}',
        };
      }
    } catch (error) {
      // Check if this is a socket exception (network error)
      final isNetworkError = error is SocketException || 
                            error.toString().contains('SocketException') ||
                            error.toString().contains('network');
                            
      return {
        'error': true,
        'networkError': isNetworkError,
        'message': 'Error fetching upcoming events: $error'
      };
    }
  }

  Future<Map<String, dynamic>> addRemindEvent(int eventId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/remind-me/$eventId/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error joining event: $error'};
    }
  }

  Future<Map<String, dynamic>> getCreatorEventsByDay(
      int creatorId, DateTime date) async {
    try {
      String formattedDate =
          "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";

      final response = await http.get(
        Uri.parse('$baseUrl/events-by-creator/$creatorId/day/$formattedDate/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error fetching events by day: $error'};
    }
  }

  Future<Map<String, dynamic>> getCreatorEventsByMonth(
      int creatorId, int year, int month) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/events-by-creator/$creatorId/month/$year/$month/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {
        'error': true,
        'message': 'Error fetching events by month: $error'
      };
    }
  }

  Future<Map<String, dynamic>> getNextHourEvent() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/next-hour/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      print('Next hour event: ${response.body}');
      return jsonDecode(response.body);
    } catch (error) {
      return {
        'error': true,
        'message': 'Error fetching next hour event: $error'
      };
    }
  }

  Future<Map<String, dynamic>> getEventDetails(int eventId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/events/$eventId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
          'Accept': 'application/json; charset=UTF-8',
          'Accept-Charset': 'UTF-8',
        },
      );
      return jsonDecode(utf8.decode(response.bodyBytes));
    } catch (error) {
      return {'error': true, 'message': 'Error fetching event details: $error'};
    }
  }

  Future<Map<String, dynamic>> getRemindMeEvents() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/remind-me-events/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
          'Accept': 'application/json; charset=UTF-8',
          'Accept-Charset': 'UTF-8',
        },
      );
      return jsonDecode(utf8.decode(response.bodyBytes));
    } catch (error) {
      return {'error': true, 'message': 'Error fetching remind me events: $error'};
    }
  }
}
