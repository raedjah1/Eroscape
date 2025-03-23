import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http/http.dart';
import 'package:pov/models/promotion.dart';
import 'package:pov/models/user.dart';
import 'package:pov/themes/constants.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/spectator.dart';
import '../../models/creator.dart';
import '../../models/hashtag.dart';
import '../../models/user_badge.dart';
import 'api_integration_service.dart';
import 'package:pov/models/activity_item.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/utils/input_sanitizer.dart';
import 'package:logging/logging.dart';
import 'dart:async';

class ProfileService {
  final APIIntegrationService apiService;
  ProfileService(this.apiService);
  final String baseUrl = apiBaseUrl;
  final _logger = Logger('ProfileService');
  
  // DNS check cache - shared across all service instances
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
  Map<String, dynamic> _createDnsErrorResponse(String message) {
    return {
      'error': true,
      'networkError': true,
      'dnsError': true,
      'message': 'Network error: Unable to connect to the server. Please check your internet connection.',
      'results': [],
      'hasNext': false,
    };
  }

  Future<void> updateProfilePicture(String picturePath) async {
    try {
      print('Token: ${apiService.token}');
      print('Request URL: $baseUrl/users/update-profile-picture/');

      final request = http.MultipartRequest(
          "POST", Uri.parse('$baseUrl/users/update-profile-picture/'));
      final file = await MultipartFile.fromPath('profile_picture', picturePath);
      request.files.add(file);
      request.headers.addAll({
        'Authorization': 'Token ${apiService.token}',
      });

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        apiService.profilePicUrl = responseData['profile_picture'];
        apiService.notifyListeners();
      } else {
        print('Failed to upload profile picture: ${response.statusCode}');
        print('Response body: ${response.body}');
        throw Exception('Failed to upload profile picture');
      }
    } catch (error) {
      print('Error updating profile picture: $error');
    }
  }

  Future<void> updateProfilePicAndUsername(
      String? picturePath, String username, DateTime? dateOfBirth, String? gender) async {
    try {
      print('Token: ${apiService.token}');
      print('Request URL: $baseUrl/users/update-profile-picture-username/');

      final request = http.MultipartRequest(
          "POST", Uri.parse('$baseUrl/users/update-profile-picture-username/'));

      if (picturePath != null) {
        final file =
            await MultipartFile.fromPath('profile_picture', picturePath);
        request.files.add(file);
      }

      final sanitizedUsername = InputSanitizer.sanitizeText(username) ?? username;
      request.fields['username'] = sanitizedUsername;
      if (dateOfBirth != null) {
        request.fields['date_of_birth'] = dateOfBirth.toIso8601String();
      }
      if (gender != null) {
        request.fields['gender'] = gender;
      }
      
      request.headers.addAll({
        'Authorization': 'Token ${apiService.token}',
      });

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = jsonDecode(response.body);

        apiService.username = username;
        apiService.profilePicUrl = responseData['profile_picture'];

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('username', username);

        apiService.notifyListeners();
      } else {
        print('Failed to upload profile picture: ${response.statusCode}');
        print('Response body: ${response.body}');
        throw Exception('Failed to upload profile picture');
      }
    } catch (error) {
      rethrow;
    }
  }

  Future<bool> checkUsernameAvailability(String username) async {
    try {
      print('Token: ${apiService.token}');
      print('Request URL: $baseUrl/users/check-username-availability/');

      final response = await http.post(
        Uri.parse('$baseUrl/users/check-username-availability/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'username': InputSanitizer.sanitizeText(username) ?? username}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['available'] ?? false;
      } else {
        print('Failed to check username availability: ${response.statusCode}');
        print('Response body: ${response.body}');
        throw Exception('Failed to check username availability');
      }
    } catch (error) {
      print('Error checking username availability: $error');
      return false;
    }
  }

  Future<Map<String, dynamic>> getSpectator() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ?? '';

      final request = await http.get(
        Uri.parse('$baseUrl/users/spectator-account/'),
        headers: {'Authorization': 'Token $token'},
      );
      
      print('Response Status Code: ${request.statusCode}');
      print('User Response Body: ${request.body}');
      
      if (request.statusCode >= 400) {
        return {
          'error': true, 
          'message': 'Server returned error code: ${request.statusCode}',
          'status_code': request.statusCode
        };
      }
      
      // Try to parse the response as JSON
      try {
        final response = jsonDecode(request.body);
        
        // Check if the response has the expected structure
        if (response is Map<String, dynamic>) {
          if (response.containsKey('data')) {
            // Standard API response with 'data' field
            if (response['data'] is Map<String, dynamic>) {
              final data = response['data'] as Map<String, dynamic>;
              
              // Handle username parsing
              if (data.containsKey('user')) {
                var username = '';
                
                if (data['user'] is Map) {
                  username = (data['user'] as Map<String, dynamic>)['username'] ?? '';
                } else if (data['user'] is String) {
                  username = data['user'];
                }
                
                apiService.username = username;
              }
              
              // Create Spectator object
              final spectator = Spectator.fromJson(data);
              apiService.spectator = spectator;
              apiService.notifyListeners();
              
              return {'data': data};
            }
          } else {
            // Direct response without 'data' wrapper - try to parse it directly
            // Create a properly structured spectator data object
            final spectatorData = {
              'pk': response['pk'] ?? 0,
              'user': response['user'],
              'is_premium': response['is_premium'] ?? false,
              'subscriptions': response['subscriptions'] ?? [],
              'interests': response['interests'] ?? [],
              'liked_visions': response['liked_visions'] ?? [],
              'watch_later': response['watch_later'] ?? [],
              'liked_comments': response['liked_comments'] ?? [],
              'watch_history': response['watch_history'] ?? [],
              'stripe_customer_id': response['stripe_customer_id'],
            };
            
            // Handle username parsing
            var username = '';
            if (response['user'] is Map) {
              username = (response['user'] as Map<String, dynamic>)['username'] ?? '';
            } else if (response['user'] is String) {
              username = response['user'];
            }
            apiService.username = username;
            
            // Create Spectator object
            final spectator = Spectator.fromJson(spectatorData);
            apiService.spectator = spectator;
            apiService.notifyListeners();
            
            return {'data': spectatorData};
          }
        }
        
        // If we reach here, the response doesn't match any known format
        return {'error': true, 'message': 'Invalid response format'};
      } catch (e) {
        print('Error parsing JSON response: $e');
        return {'error': true, 'message': 'Invalid JSON response: $e'};
      }
    } catch (e) {
      print('Error loading spectator: $e');
      return {'error': true, 'message': 'There was an error: $e'};
    }
  }

  Future<List<HashTag>> getInterests() async {
    // First check DNS resolution
    if (!await _canResolveHost()) {
      _logger.warning('DNS resolution failed for getInterests API call');
      return [];
    }
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ?? '';

      if (token.isEmpty) {
        print('Error fetching interests: Token is missing');
        return [];
      }

      final response = await http.get(
        Uri.parse('$baseUrl/users/interest/'),
        headers: {'Authorization': 'Token $token'},
      );

      print('Response Status Code: ${response.statusCode}');
      print('Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['data'] != null) {
          return (data['data'] as List).map((i) => HashTag.fromJson(i)).toList();
        } else {
          print('No data found in response');
          return [];
        }
      } else {
        return [];
      }
    } catch (e) {
      print('Error fetching interests: $e');
      return [];
    }
  }

  Future<List<HashTag>> searchInterests(String query) async {
    try {
      final sanitizedQuery = InputSanitizer.sanitizeText(query) ?? query;

      final response = await http.post(
        Uri.parse('$baseUrl/users/search-interests/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'search_text': sanitizedQuery}),
      );
      final data = jsonDecode(response.body);
      if (data['data'] != null) {
        return (data['data'] as List).map((i) => HashTag.fromJson(i)).toList();
      } else {
        print('No data found in response');
        return [];
      }
    } catch (e) {
      print('Error searching interests: $e');
      return [];
    }
  }

  Future<bool> addRemoveInterest(Map<String, dynamic> interestsPayload) async {
    try {

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ?? '';

      final response = await http.post(
        Uri.parse('$baseUrl/users/add-remove-interest/'),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(interestsPayload),
      );
      return response.statusCode == 200;
    } catch (e) {
      print('Error adding/removing interest: $e');
      return false;
    }
  }

  Future<List<HashTag>> getUserInterests() async {
    // First check DNS resolution
    if (!await _canResolveHost()) {
      _logger.warning('DNS resolution failed for getUserInterests API call');
      return [];
    }
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ?? '';

      if (token.isEmpty) {
        print('Error fetching interests: Token is missing');
        return [];
      }

      final response = await http.get(
        Uri.parse('$baseUrl/users/get-user-interests/'),
        headers: {'Authorization': 'Token $token'},
      );

      print('Response Status Code: ${response.statusCode}'); // Debugging line
      print('User Response Body: ${response.body}'); // Debugging line

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['interests'] != null) {
          return (data['interests'] as List)
              .map((i) => HashTag.fromJson(i))
              .toList();
        } else {
          print('No interests data found in response');
          return [];
        }
      } else {
        print(
            'Error fetching interests: ${response.statusCode} - ${response.body}');
        return [];
      }
    } catch (e) {
      print('Error fetching interests: $e');
      return [];
    }
  }

  Future<List<HashTag>> getOrCreateInterests(List<String> interests) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/get-create-interests/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'interests': interests.map((i) => InputSanitizer.sanitizeHashtag(i) ?? i).toList()
        }),
      );
      final data = jsonDecode(response.body);
      return (data['interests'] as List)
          .map((i) => HashTag.fromJson(i))
          .toList();
    } catch (e) {
      print('Error getting or creating interests: $e');
      return [];
    }
  }

  Future<Creator?> createCreatorAccount(double subscriptionPrice) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/create-creator-account/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'subscription_price': subscriptionPrice}),
      );
      final data = jsonDecode(response.body);
      return Creator.fromJson(data['data']);
    } catch (e) {
      print('Error creating creator account: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>> getCreatorAccount() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users/creator-account/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (e) {
      print('Error fetching creator account: $e');
      return {'error': true, 'message': 'Failed to fetch creator account'};
    }
  }

  List<Creator>? _cachedPopularCreators;

  Future<Map<String, dynamic>> getPopularCreators({int page = 1, String? interest}) async {
    // First check DNS resolution
    if (!await _canResolveHost()) {
      _logger.warning('DNS resolution failed for getPopularCreators API call');
      return _createDnsErrorResponse('Failed to load popular creators');
    }

    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      var url = '$baseUrl/users/popular-creators/?page=$page';
      if (interest != null) {
        url += '&interest=$interest';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {'Authorization': 'Token $token'},
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);

        final List<dynamic> creatorList = responseData['results'];
        final List<Creator> creators = [];

        for (var item in creatorList) {
          creators.add(Creator.fromJson(item));
        }

        if (page == 1) {
          _cachedPopularCreators = creators;
        }

        return {
          'results': creators,
          'hasNext': responseData['next'] != null,
        };
      } else {
        return {
          'error': true,
          'networkError': false,
          'message': 'Failed to get popular creators: ${response.statusCode}',
          'results': <Creator>[],
          'hasNext': false,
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
        'message': 'Error fetching popular creators: $error',
        'results': <Creator>[],
        'hasNext': false,
      };
    }
  }

  Future<Map<String, dynamic>> getCreatorLiveStatus(int creatorId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users/creator-live-status/$creatorId/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (e) {
      print('Error fetching creator live status: $e');
      return {'error': true, 'message': 'Failed to fetch creator live status'};
    }
  }

  Future<List<Creator>> searchCreators(String query, {String? interest}) async {
    try {
      final sanitizedQuery = InputSanitizer.sanitizeText(query) ?? query;

      final response = await http.post(
        Uri.parse('$baseUrl/users/creators/search/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'search_text': sanitizedQuery,
          if (interest != null) 'interest': interest,
        }),
      );
      final data = jsonDecode(response.body);
      
      if (data['results'] != null) {
        return (data['results'] as List).map((c) => Creator.fromJson(c)).toList();
      }

      return [];
    } catch (e) {
      print('Error searching creators: $e');
      return [];
    }
  }

  Future<List<UserBadge>> getAllBadges() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users/badges/all/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      final data = jsonDecode(response.body);
      return (data as List).map((b) => UserBadge.fromJson(b)).toList();
    } catch (e) {
      print('Error fetching all badges: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> getUserProfile() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users/get_user_profile/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
        },
      );

      print('User profile response status: ${response.statusCode}');
      print('User profile response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data;
      } else {
        throw Exception('Failed to load user profile');
      }
    } catch (e) {
      print('Error fetching profile data: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<List<UserBadge>> getUserBadges() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users/badges/user/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      final data = jsonDecode(response.body);
      return (data as List).map((b) => UserBadge.fromJson(b)).toList();
    } catch (e) {
      print('Error fetching user badges: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> sendInvite(Creator creator, int visionId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/send-collab-invite/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'invited_creator_id': creator.pk,
          'vision_id': visionId,
        }),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to send collab invite: ${response.body}');
      }
    } catch (e) {
      print('Error sending collab invite: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> cancelInvite(Creator creator) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/cancel_invite/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'creator_id': creator.pk,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to cancel invite');
      }
    } catch (e) {
      print('Error canceling invite: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> getAnalyticsOverview({int timeSpan = 30}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users/analytics/overview/?time_span=$timeSpan'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to get analytics overview');
      }
    } catch (e) {
      print('Error getting analytics overview: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> getAnalyticsDetailed({int timeSpan = 30}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users/analytics/detailed/?time_span=$timeSpan'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to get detailed analytics');
      }
    } catch (e) {
      print('Error getting detailed analytics: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> getAnalyticsAudience({int timeSpan = 30}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users/analytics/audience/?time_span=$timeSpan'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to get audience analytics');
      }
    } catch (e) {
      print('Error getting audience analytics: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<List<Map<String, dynamic>>> getCollabInvites() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users/collab-invites/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
        },
      );

      if (response.statusCode == 200) {
        List<dynamic> invites = jsonDecode(response.body);
        return invites.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to get collab invites');
      }
    } catch (e) {
      print('Error getting collab invites: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getActivePromotions() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users/active-promotions/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
        },
      );

      if (response.statusCode == 200) {
        List<dynamic> promotionsJson = jsonDecode(response.body);
        return promotionsJson.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to get active promotions');
      }
    } catch (e) {
      print('Error getting active promotions: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> acceptCollabInvite(int inviteId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/accept-collab-invite/$inviteId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to accept collab invite');
      }
    } catch (e) {
      print('Error accepting collab invite: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> declineCollabInvite(int inviteId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/decline-collab-invite/$inviteId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to decline collab invite');
      }
    } catch (e) {
      print('Error declining collab invite: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> addPromotion(Map<String, dynamic> promotionData) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/subscriptions/create-promotion/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(promotionData),
      );
      print('Response status code: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to create promotion');
      }
    } catch (e) {
      print('Error creating promotion: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> cancelPromotion(int promotionId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/subscriptions/delete-promotion/$promotionId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to cancel promotion');
      }
    } catch (e) {
      print('Error canceling promotion: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<List<ActivityItem>> getActivities() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users/activities/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return (data['activities'] as List).map((item) => ActivityItem.fromJson(item)).toList();
      } else {
        throw Exception('Failed to load activities');
      }
    } catch (e) {
      print('Error fetching activities: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> removeActivity(int activityId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/remove-activity/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'activity_id': activityId,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to remove activity: ${response.body}');
      }
    } catch (e) {
      print('Error removing activity: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> verifyVRCode(String code) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/verify-vr-code/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({'code': code}),
      );

      final responseData = jsonDecode(response.body);
      return {
        'valid': responseData['valid'] ?? false,
        'message': responseData['message'],
        'status': response.statusCode,
      };
    } catch (error) {
      print('Error verifying VR code: $error');
      return {
        'valid': false,
        'message': 'An unexpected error occurred',
        'status': 500,
      };
    }
  }

  Future<List<User>> getBlockedUsers() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      final response = await http.get(
        Uri.parse('$baseUrl/users/blocked-users/'),
        headers: {'Authorization': 'Token $token'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => User.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load blocked users');
      }
    } catch (e) {
      print('Error getting blocked users: $e');
      return [];
    }
  }

  Future<bool> blockUser(int userId) async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      final response = await http.post(
        Uri.parse('$baseUrl/users/block-user/'),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({'user_id': userId}),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error blocking user: $e');
      return false;
    }
  }


  Future<bool> unblockUser(int userId) async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      final response = await http.post(
        Uri.parse('$baseUrl/users/unblock-user/'),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({'user_id': userId}),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error unblocking user: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>> updateUserDetails(String username, String bio, File? profilePicture, File? profileBanner) async {
    try {
      var request = http.MultipartRequest(
        'PUT',
        Uri.parse('$baseUrl/users/update-user-details/'),
      );

      request.headers['Authorization'] = 'Token ${apiService.token}';

      final sanitizedUsername = InputSanitizer.sanitizeText(username) ?? username;
      final sanitizedBio = InputSanitizer.sanitizeText(bio) ?? bio;

      request.fields['username'] = sanitizedUsername;
      request.fields['bio'] = sanitizedBio;

      if (profilePicture != null) {
        request.files.add(await http.MultipartFile.fromPath('profile_picture', profilePicture.path));
      }

      if (profileBanner != null) {
        request.files.add(await http.MultipartFile.fromPath('profile_banner', profileBanner.path));
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        print('Failed to update user details: ${response.statusCode} - ${response.body}');
        return {'error': true, 'message': 'Failed to update user details'};
      }
    } catch (e) {
      print('Error updating user details: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> changePassword(String hashedCurrentPassword, String hashedNewPassword) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/change-password/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'current_password': hashedCurrentPassword,
          'new_password': hashedNewPassword,
        }),
      );

      if (response.statusCode == 200) {
        return {'success': true, 'message': 'Password changed successfully'};
      } else {
        final errorData = jsonDecode(response.body);
        return {'success': false, 'message': errorData['message'] ?? 'Failed to change password'};
      }
    } catch (e) {
      print('Error changing password: $e');
      return {'success': false, 'message': 'An unexpected error occurred'};
    }
  }

  Future<Map<String, dynamic>> initiateTwoFactorAuth(String phoneNumber) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/initiate-two-factor-auth/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'phone_number': phoneNumber}),
      );

      if (response.statusCode == 200) {
        return {'success': true, ...jsonDecode(response.body)};
      } else {
        return {'success': false, 'message': 'Failed to initiate two-factor authentication'};
      }
    } catch (e) {
      print('Error initiating two-factor authentication: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> verifyTwoFactorAuth(String code) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/verify-two-factor-auth/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'code': code}),
      );

      if (response.statusCode == 200) {
        return {'success': true, ...jsonDecode(response.body)};
      } else {
        return {'success': false, 'message': 'Failed to verify two-factor authentication'};
      }
    } catch (e) {
      print('Error verifying two-factor authentication: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> disableTwoFactorAuth() async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/disable-two-factor-auth/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to disable two-factor authentication');
      }
    } catch (e) {
      print('Error disabling two-factor authentication: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<List<Vision>> getWatchHistory() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users/watch-history/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => Vision.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load watch history');
      }
    } catch (e) {
      print('Error getting watch history: $e');
      return [];
    }
  }

  Future<bool> removeFromWatchHistory(int visionId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/users/watch-history/$visionId/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error removing from watch history: $e');
      return false;
    }
  }

  Future<bool> clearWatchHistory() async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/users/watch-history/clear/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error clearing watch history: $e');
      return false;
    }
  }

  Future<bool> addToWatchHistory(int visionId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/watch-history/add/'),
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

  Future<Map<String, dynamic>> sendSupportRequest(String issueType, String additionalInfo) async {
    try {
      final sanitizedIssueType = InputSanitizer.sanitizeText(issueType) ?? issueType;
      final sanitizedAdditionalInfo = InputSanitizer.sanitizeText(additionalInfo) ?? additionalInfo;

      final response = await http.post(
        Uri.parse('$baseUrl/users/support-request/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'issue_type': sanitizedIssueType,
          'additional_info': sanitizedAdditionalInfo,
        }),
      );

      if (response.statusCode == 200) {
        return {'success': true, 'message': 'Support request sent successfully'};
      } else {
        final errorData = jsonDecode(response.body);
        return {'success': false, 'message': errorData['message'] ?? 'Failed to send support request'};
      }
    } catch (e) {
      print('Error sending support request: $e');
      return {'success': false, 'message': 'An unexpected error occurred'};
    }
  }

  Future<Map<String, dynamic>> sendPasswordResetLink(String email) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/reset-password/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': InputSanitizer.sanitizeEmail(email) ?? email}),
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': 'Password reset link sent successfully'
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'message': errorData['message'] ?? 'Failed to send reset link'
        };
      }
    } catch (e) {
      print('Error sending password reset link: $e');
      return {
        'success': false,
        'message': 'An unexpected error occurred'
      };
    }
  }

  Future<Map<String, dynamic>> updateFCMToken(String fcmToken) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedToken = prefs.getString('auth_token');

      print('Stored token: $storedToken');

      final response = await http.post(
        Uri.parse('$baseUrl/users/update-fcm-token/'),
        headers: {
          'Authorization': 'Token $storedToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'fcm_token': fcmToken}),
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': 'FCM token updated successfully'
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'message': errorData['message'] ?? 'Failed to update FCM token'
        };
      }
    } catch (e) {
      print('Error updating FCM token: $e');
      return {
        'success': false,
        'message': 'An unexpected error occurred'
      };
    }
  }

  Future<Map<String, dynamic>> initiateEmailVerification(String email, {bool isForgotPassword = false}) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/initiate-email-verification/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'is_forgot_password': isForgotPassword,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'],
          'request_id': data['request_id'],
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {'success': false, 'message': errorData['error'] ?? 'Failed to initiate email verification'};
      }
    } catch (e) {
      print('Error initiating email verification: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> verifyEmail({
    required String code,
    required String email,
    required String requestId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/verify-email/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'code': code,
          'email': email,
          'request_id': requestId,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'message': data['message']};
      } else {
        final errorData = jsonDecode(response.body);
        return {'success': false, 'message': errorData['error'] ?? 'Failed to verify email'};
      }
    } catch (e) {
      print('Error verifying email: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> resendEmailVerificationCode(String email) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/resend-verification-code/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'],
          'request_id': data['request_id'],
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {'success': false, 'message': errorData['error'] ?? 'Failed to resend verification code'};
      }
    } catch (e) {
      print('Error resending verification code: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String newPassword,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/reset-password/confirm/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'new_password': newPassword,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'message': data['message'] ?? 'Password reset successfully'};
      } else {
        final errorData = jsonDecode(response.body);
        return {'success': false, 'message': errorData['error'] ?? 'Failed to reset password'};
      }
    } catch (e) {
      print('Error resetting password: $e');
      return {'success': false, 'message': 'An unexpected error occurred'};
    }
  }

  Future<bool> updateUserCountry(String? countryCode, String? countryName) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/update-country/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'country_code': countryCode,
          'country_name': countryName,
        }),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error updating user country: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>> getNotificationSettings() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users/notification-settings/get/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to fetch notification settings');
      }
    } catch (e) {
      print('Error fetching notification settings: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> updateNotificationSettings(Map<String, bool> settings) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/users/notification-settings/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(settings),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to update notification settings');
      }
    } catch (e) {
      print('Error updating notification settings: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> toggleCreatorReminder(int creatorId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/toggle-creator-reminder/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'creator_id': creatorId}),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to toggle creator reminder');
      }
    } catch (e) {
      print('Error toggling creator reminder: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> getCreatorReminders() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users/creator-reminders/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to fetch creator reminders');
      }
    } catch (e) {
      print('Error fetching creator reminders: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> reportContent({
    required String type,
    required int reportedUserId,
    String? reason,
    int? visionId,
    String? chatMessage,
    int? commentId,
  }) async {
    try {
      final Map<String, dynamic> reportData = {
        'type': type,
        'reported_user_id': reportedUserId,
        if (reason != null) 'reason': (InputSanitizer.sanitizeText(reason) ?? reason),
        if (visionId != null) 'vision_id': visionId,
        if (chatMessage != null) 'chat_message': (InputSanitizer.sanitizeText(chatMessage) ?? chatMessage),
        if (commentId != null) 'comment_id': commentId,
      };

      final response = await http.post(
        Uri.parse('$baseUrl/users/report/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(reportData),
      );

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'],
          'report_id': data['report_id'],
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'message': errorData['error'] ?? 'Failed to submit report',
        };
      }
    } catch (e) {
      print('Error submitting report: $e');
      return {
        'success': false,
        'message': 'An unexpected error occurred while submitting the report',
      };
    }
  }
}
