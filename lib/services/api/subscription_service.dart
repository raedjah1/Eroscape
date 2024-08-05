import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:pov/themes/constants.dart';
import 'api_integration_service.dart';
import '../../models/creator.dart';
import '../../models/promotion.dart';

class SubscriptionsService {
  final APIIntegrationService apiService;
  SubscriptionsService(this.apiService);
  final String baseUrl = '${apiBaseUrl}subscriptions';

  Future<Map<String, dynamic>> subscribe(int creatorId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/subscribe/$creatorId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error subscribing: $error'};
    }
  }

  Future<List<Creator>> getSubscriptions() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/subscriptions/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      final data = jsonDecode(response.body);
      return (data['data'] as List).map((c) => Creator.fromJson(c)).toList();
    } catch (error) {
      print('Error getting subscriptions: $error');
      return [];
    }
  }

  Future<Map<String, dynamic>> updateCreatorPrice(double newPrice) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/update-creator-price/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({'price': newPrice}),
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error updating creator price: $error'};
    }
  }

  Future<List<Creator>> getSubscribedCreators() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/subscribed-creators/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      final data = jsonDecode(response.body);
      return (data['results'] as List).map((c) => Creator.fromJson(c)).toList();
    } catch (error) {
      print('Error getting subscribed creators: $error');
      return [];
    }
  }

  Future<Map<String, dynamic>> checkSubscriptionStatus(int creatorId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/subscription-status/$creatorId/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error checking subscription status: $error'};
    }
  }

  Future<Map<String, dynamic>> unsubscribe(int creatorId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/unsubscribe/$creatorId/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error unsubscribing: $error'};
    }
  }

  Future<Promotion> createPromotion(Map<String, dynamic> promotionData) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/create-promotion/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode(promotionData),
      );
      final data = jsonDecode(response.body);
      return Promotion.fromJson(data['data']);
    } catch (error) {
      throw Exception('Error creating promotion: $error');
    }
  }

  Future<bool> deletePromotion(int promotionId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/delete-promotion/$promotionId/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return response.statusCode == 200;
    } catch (error) {
      print('Error deleting promotion: $error');
      return false;
    }
  }
}