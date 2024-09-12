import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/http.dart';
import 'package:pov/themes/constants.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/spectator.dart';
import '../../models/creator.dart';
import '../../models/hashtag.dart';
import '../../models/user_badge.dart';
import 'api_integration_service.dart';

class ProfileService {
  final APIIntegrationService apiService;
  ProfileService(this.apiService);
  final String baseUrl = apiBaseUrl;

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
      String? picturePath, String username) async {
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

      request.fields['username'] = username;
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
      print('Error updating profile picture: $error');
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
        body: jsonEncode({'username': username}),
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
      print("Token: " + apiService.token);

      final request = await http.get(
        Uri.parse('$baseUrl/users/spectator-account/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      final response = jsonDecode(request.body);
      apiService.username = response['data']['user'];
      apiService.spectator = Spectator.fromJson(response['data']);
      apiService.notifyListeners();
      return {'data': apiService.spectator};
    } catch (e) {
      return {'error': true, 'message': 'There was an error!'};
    }
  }

  Future<List<HashTag>> getInterests() async {
    try {
      print("Token: " + apiService.token);

      final response = await http.get(
        Uri.parse('$baseUrl/users/interest/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      final data = jsonDecode(response.body);
      if (data['data'] != null) {
        return (data['data'] as List).map((i) => HashTag.fromJson(i)).toList();
      } else {
        print('No data found in response');
        return [];
      }
    } catch (e) {
      print('Error fetching interests: $e');
      return [];
    }
  }

  Future<List<HashTag>> searchInterests(String query) async {
    print("Token: " + apiService.token);

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/search-interests/'),
        headers: {
          'Authorization': 'Token 8e494faf98c3eb0e2f49104981c8f7316c398c76',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'search_text': query}),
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
      final response = await http.post(
        Uri.parse('$baseUrl/users/add-remove-interest/'),
        headers: {
          'Authorization': 'Token 8e494faf98c3eb0e2f49104981c8f7316c398c76',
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
      print('Response Body: ${response.body}'); // Debugging line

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
        body: jsonEncode({'interests': interests}),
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

  List<Creator>? _cachedPopularCreators; // In-memory cache for popular creators

  Future<List<Creator>> getPopularCreators() async {
    // Return cached data if available
    if (_cachedPopularCreators != null) {
      return _cachedPopularCreators!;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ?? '';

      if (token.isEmpty) {
        print('Error fetching popular creators: Token is missing');
        return [];
      }

      final response = await http.get(
        Uri.parse('$baseUrl/users/popular-creators/'),
        headers: {'Authorization': 'Token $token'},
      );

      print('Response Status Code: ${response.statusCode}');
      print('Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['results'] != null) {
          _cachedPopularCreators = (data['results'] as List)
              .map((c) => Creator.fromJson(c))
              .toList();
          return _cachedPopularCreators!;
        } else {
          print('No popular creators data found in response');
          return [];
        }
      } else {
        print('Error fetching popular creators: ${response.statusCode} - ${response.body}');
        return [];
      }
    } catch (e) {
      print('Error fetching popular creators: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> updateUserDetails(
      String username, String firstName, String lastName) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/users/update-user-details/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'username': username,
          'first_name': firstName,
          'last_name': lastName,
        }),
      );
      return jsonDecode(response.body);
    } catch (e) {
      print('Error updating user details: $e');
      return {'error': true, 'message': 'Failed to update user details'};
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
      final response = await http.post(
        Uri.parse('$baseUrl/users/creators/search/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'search_text': query,
          if (interest != null) 'interest': interest,
        }),
      );
      final data = jsonDecode(response.body);
      return (data['results'] as List).map((c) => Creator.fromJson(c)).toList();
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
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ?? '';

      if (token.isEmpty) {
        throw Exception('Token is missing');
      }

      print('Fetching user profile with token: $token'); // Debugging line

      final response = await http.get(
        Uri.parse('$baseUrl/users/get_user_profile/'),
        headers: {
          'Authorization': 'Token $token',
        },
      );

      print(
          'User profile response status: ${response.statusCode}'); // Debugging line
      print('User profile response body: ${response.body}'); // Debugging line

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

  Future<Map<String, dynamic>> sendInvite(
      Creator creator, int visionId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/users/send_invite/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'creator_id': creator.pk,
          'vision_id': visionId,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to send invite');
      }
    } catch (e) {
      print('Error sending invite: $e');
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
}
