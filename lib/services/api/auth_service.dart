// Handles authentication-related actions.


import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_integration_service.dart';

class AuthService {
  final APIIntegrationService apiService;

  AuthService(this.apiService);

  final String baseUrl = 'http://127.0.0.1:8000';
  //final String baseUrl = 'http://127.0.0.1:8000';

  Future<Map<String, dynamic>> register(String username, String firstname, String lastname, String email, String password) async {
    try {
      final payload = {
        'username': username.trim(),
        'first_name': firstname.trim(),
        'last_name': lastname.trim(),
        'email': email.trim(),
        'password': password.trim(),
      };

      final request = await http.post(
        Uri.parse('$baseUrl/users/register/'),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode(payload),
      );

      print("Request payload: $payload");
      print("Response status: ${request.statusCode}");
      print("Response body: ${request.body}");

      final Map<String, dynamic> response = jsonDecode(request.body);

      if (request.statusCode == 201) {
        apiService.token = response['token'];
        apiService.id = response['user']['pk'].toString();
        apiService.profilePicUrl = response['user']['profile_picture_url'];
        await apiService.profileService.getSpectator();
        await apiService.box.write('username', username);
        await apiService.box.write('password', password);
        apiService.notifyListeners();
        return response;
      } else {
        return {
          'error': true,
          'message': response['message'] ?? 'Registration failed'
        };
      }
    } catch (error) {
      print("Error: $error");
      return {'error': true, 'message': 'There was a problem registering you'};
    }
  }

  Future<Map<String, dynamic>> login(String username, String password) async {
    try {
      final payload = {
        'username': username.trim(),
        'password': password.trim(),
      };
      final request = await http.post(
        Uri.parse('$baseUrl/users/login/'),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode(payload),
      );
      final Map<String, dynamic> response = jsonDecode(request.body);
      await apiService.box.write('username', username);
      await apiService.box.write('password', password);
      if (response.containsKey('error')) {
        return response;
      }
      apiService.token = response['token'];
      apiService.id = response['user']['pk'].toString();
      apiService.profilePicUrl = response['user']['profile_picture_url'];
      apiService.notifyListeners();
      return response;
    } catch (error) {
      return {'error': true, 'message': 'There was a problem logging you in'};
    }
  }
}

