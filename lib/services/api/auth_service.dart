import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:crypto/crypto.dart';
import 'package:pov/themes/constants.dart';
import 'api_integration_service.dart';
import 'package:pov/utils/input_sanitizer.dart';

class AuthService {
  final APIIntegrationService apiService;
  AuthService(this.apiService);
  final String baseUrl = apiBaseUrl;

  String _hashPassword(String password) {
    var bytes = utf8.encode(password);
    var digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<Map<String, dynamic>> register(String firstname, String lastname,
      String email, String password, String passwordConfirmation) async {
    try {
      if (password != passwordConfirmation) {
        return {'error': true, 'message': 'Passwords do not match'};
      }

      final sanitizedFirstname = InputSanitizer.sanitizeText(firstname) ?? firstname;
      final sanitizedLastname = InputSanitizer.sanitizeText(lastname) ?? lastname;
      final sanitizedEmail = InputSanitizer.sanitizeEmail(email) ?? email;

      final payload = {
        'firstname': sanitizedFirstname,
        'lastname': sanitizedLastname,
        'email': sanitizedEmail,
        'password': password.trim(),
        'password_confirmation': passwordConfirmation.trim(),
      };

      final response = await http.post(
        Uri.parse('$baseUrl/users/register/'),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode(payload),
      );

      print("Request payload: $payload");
      print("Response status: ${response.statusCode}");
      print("Response body: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        return _handleAuthResponse(response, null, password);
      } else if (response.statusCode == 400) {
        final responseData = jsonDecode(response.body);
        return {'error': true, 'message': responseData['error']};
      } else {
        return {
          'error': true,
          'message': 'An unexpected error occurred. Please try again later.'
        };
      }
    } catch (error) {
      print("Error: $error");
      return {'error': true, 'message': 'There was a problem registering you'};
    }
  }

  Future<Map<String, dynamic>> signIn(String username, String password) async {
    try {
      final sanitizedUsername = InputSanitizer.sanitizeUsername(username.trim()) ?? username.trim();

      final payload = {
        'username': sanitizedUsername,
        'password': password.trim(), // Send plaintext password
      };
      final response = await http.post(
        Uri.parse('$baseUrl/users/sign-in/'),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode(payload),
      );

      print("Request payload: $payload");
      print("Response status: ${response.statusCode}");
      print("Response body: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        return _handleAuthResponse(response, username, password);
      } else if (response.statusCode == 400) {
        print('Invalid credentials. Please try again.');
        return {
          'error': true,
          'message': 'Invalid credentials. Please try again.'
        };
      } else if (response.statusCode == 404) {
        print('Endpoint not found. Please check the URL.');
        return {
          'error': true,
          'message': 'Endpoint not found. Please check the URL.'
        };
      } else {
        print('An unexpected error occurred. Please try again later.');
        return {
          'error': true,
          'message': 'An unexpected error occurred. Please try again later.'
        };
      }
    } catch (error) {
      print("Error: $error");
      return {'error': true, 'message': 'There was a problem signing you in'};
    }
  }

  Future<Map<String, dynamic>> signInGoogle(String credential) async {
    try {
      final payload = {'credential': credential};
      final response = await http.post(
        Uri.parse('$baseUrl/users/sign-in-google/'),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode(payload),
      );

      print(response.toString());

      return _handleAuthResponse(response);
    } catch (error) {
      return {
        'error': true,
        'message': 'There was a problem signing in with Google'
      };
    }
  }

  Future<Map<String, dynamic>> signInFacebook(Map<String, dynamic> userData) async {
    try {
      final sanitizedEmailFB = InputSanitizer.sanitizeEmail(userData['email']) ?? userData['email'];
      final sanitizedFirstName = InputSanitizer.sanitizeText(userData['first_name']) ?? userData['first_name'];
      final sanitizedLastName = InputSanitizer.sanitizeText(userData['last_name']) ?? userData['last_name'];

      final payload = {
        'email': sanitizedEmailFB,
        'first_name': sanitizedFirstName,
        'last_name': sanitizedLastName,
        'profile_picture': userData['picture']['data']['url'],
      };

      final response = await http.post(
        Uri.parse('$baseUrl/users/sign-in-facebook/'),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode(payload),
      );
      
      return _handleAuthResponse(response);
    } catch (error) {
      return {
        'error': true,
        'message': 'There was a problem signing in with Facebook'
      };
    }
  }

  Future<Map<String, dynamic>> signInApple(String accessToken,
      {String? refreshToken}) async {
    try {
      final payload = {
        'access_token': accessToken,
        if (refreshToken != null) 'refresh_token': refreshToken,
      };
      final response = await http.post(
        Uri.parse('$baseUrl/users/sign-in-apple/'),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode(payload),
      );
      return _handleAuthResponse(response);
    } catch (error) {
      return {
        'error': true,
        'message': 'There was a problem signing in with Apple'
      };
    }
  }

  Future<Map<String, dynamic>> checkSignInStatus(String code) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users/auth/check-signin-status/?code=$code'),
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {
        'error': true,
        'message': 'There was a problem checking the sign-in status'
      };
    }
  }

  Future<Map<String, dynamic>> _handleAuthResponse(http.Response response,
      [String? username, String? password]) async {
    try {
      print(response.body);

      final Map<String, dynamic> responseData = jsonDecode(response.body);

      print("ResponseJSON: ");
      print(responseData);

      if (response.statusCode == 200 || response.statusCode == 201) {
        apiService.token = responseData['token'];
        apiService.id = responseData['user_id'].toString();
        apiService.profilePicUrl = responseData['profile_picture_url'] ?? '';
        apiService.coverPicUrl = responseData['cover_picture_url'] ?? '';

        if (username != null && password != null) {
          await apiService.box.write('username', username);
          await apiService.box.write('password', password);
        }

        await apiService.profileService.getSpectator();
        apiService.notifyListeners();
        
        // Check if this is a first login
        // If the API doesn't provide this flag, determine based on username or new_user flag
        if (!responseData.containsKey('is_first_login')) {
          final String? responseUsername = responseData['username'];
          final bool isNewUser = responseData['new_user'] == true;
          final bool hasEmailAsUsername = responseUsername != null && responseUsername.contains('@');
          final bool isFirstLogin = isNewUser || 
                                   responseUsername == null || 
                                   responseUsername.isEmpty || 
                                   hasEmailAsUsername;
          responseData['is_first_login'] = isFirstLogin;
          
          // For debugging
          print("Is first login: $isFirstLogin (new_user: $isNewUser, username: $responseUsername)");
        }
        
        return responseData;
      } else {
        return {
          'error': true,
          'message': responseData['error'] ?? 'Authentication failed'
        };
      }
    } catch (e) {
      print("Error: $e");
      return {
        'error': true,
        'message': 'There was a problem processing the response'
      };
    }
  }

  Future<Map<String, dynamic>> initiateEmailVerification(String email) async {
    try {
      final sanitizedVerificationEmail = InputSanitizer.sanitizeEmail(email) ?? email;
      final response = await http.post(
        Uri.parse('$apiBaseUrl/users/initiate-email-verification/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': sanitizedVerificationEmail}),
      );

      if (response.statusCode == 200) {
        return {'success': true, ...jsonDecode(response.body)};
      } else {
        final errorData = jsonDecode(response.body);
        return {'success': false, 'message': errorData['error'] ?? 'Failed to initiate email verification'};
      }
    } catch (e) {
      print('Error initiating email verification: $e');
      return {'success': false, 'message': e.toString()};
    }
  }
}
