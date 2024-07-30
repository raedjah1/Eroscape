// Handles authentication-related actions.


import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_integration_service.dart';

class AuthService {
  final APIIntegrationService apiService;

  AuthService(this.apiService);

  final String baseUrl = 'https://pov-a5977ac860ee.herokuapp.com';

  Future<Map<String, dynamic>> register(String username, String firstname, String lastname, String email, String password) async {
    try {
      final payload = {
        'username': username.trim(),
        'firstname': firstname,
        'lastname': lastname,
        'email': email,
        'password': password.trim(),
      };
      final request = await http.post(
        Uri.parse('$baseUrl/users/register/'),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode(payload),
      );

      final Map<String, dynamic> response = jsonDecode(request.body);
      if (response.containsKey('error')) {
        return {'error': true, 'message': 'Password or Username is wrong'};
      }
      apiService.token = response['token'];
      apiService.id = response['user']['pk'].toString();
      apiService.profilePicUrl = response['user']['profile_picture_url'];
      await apiService.profileService.getSpectator();
      await apiService.box.write('username', username);
      await apiService.box.write('password', password);
      apiService.notifyListeners();
      return response;
    } catch (error) {
      return {'error': true, 'message': 'There was a problem logging you in'};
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

