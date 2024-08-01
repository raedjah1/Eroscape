//Handles profile-related actions

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/http.dart';
import '../../models/spectator.dart';
import 'api_integration_service.dart';

class ProfileService {
  final APIIntegrationService apiService;

  ProfileService(this.apiService);

  final String baseUrl = 'https://pov-a5977ac860ee.herokuapp.com';

  Future<void> updateProfilePicture(String picturePath) async {
    try {
      final request = http.MultipartRequest("POST", Uri.parse('$baseUrl/users/update-profile-picture/'));
      final file = await MultipartFile.fromPath('profile_picture', picturePath);
      request.files.add(file);
      request.headers.addAll({'Authorization': 'Token ${apiService.token}'});

      request.send().then((response) {
        http.Response.fromStream(response).then((value) {
          final response = jsonDecode(value.body);
          apiService.profilePicUrl = response['profile_picture'];
          apiService.notifyListeners();
        });
      });
    } catch (error) {
      print('Error updating profile picture: $error');
    }
  }

  Future<Map<String, dynamic>> getSpectator() async {
    try {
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
}
