import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:pov/themes/constants.dart'; // Ensure this is correctly pointing to your constants
import 'package:shared_preferences/shared_preferences.dart';
import 'api_integration_service.dart';
import '../../models/creator.dart';
import '../../models/promotion.dart';
import '../../providers/SubscriptionProvider.dart';

class SubscriptionsService {
  final APIIntegrationService apiService;
  SubscriptionsService(this.apiService);

  // Assuming apiBaseUrl is like "https://example.com/api/"
  final String baseUrl = '${apiBaseUrl}subscriptions';

  Future<Map<String, dynamic>> subscribe(int creatorId, SubscriptionType type) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/subscribe/$creatorId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({
          'subscription_type': type == SubscriptionType.free ? 'free' : 'paid',
        }),
      );
      return jsonDecode(response.body);
    } catch (error) {
      print('Error subscribing: $error');
      return {'error': true, 'message': 'Error subscribing: $error'};
    }
  }

  Future<List<Creator>> getSubscriptions() async {
    try {
      final response = await http.get(
        Uri.parse(baseUrl), // No need to append "/subscriptions/"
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
  Future<List<Creator>> getSubscribedCreators({int page = 1, int perPage = 10}) async {
    try {
      // Retrieve the token from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ?? '';

      // Check if token is available, if not return an empty list
      if (token.isEmpty) {
        print('Token is missing');
        return [];
      }

      // Make the API call with pagination
      final response = await http.get(
        Uri.parse('$baseUrl/subscribed-creators/?page=$page&per_page=$perPage'),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
      );

      // Log request details for debugging
      print('Request URL: ${response.request?.url}');
      print('Request headers: ${response.request?.headers}');
      print('Response status code: ${response.statusCode}');
      print('Response body: ${response.body}');

      // Check if the response is successful (status code 200)
      if (response.statusCode == 200) {
        final decodedData = jsonDecode(response.body) as Map<String, dynamic>;

        // Extract the list from 'results' and return the list of Creator objects
        final data = decodedData['results'] as List<dynamic>?;

        if (data == null || data.isEmpty) {
          print('No subscribed creators found.');
          return [];
        }

        return data.map((c) => Creator.fromJson(c as Map<String, dynamic>)).toList();
      } else {
        // If the response code is not 200, print error message
        print('Failed to fetch subscribed creators. Status code: ${response.statusCode}, Message: ${response.body}');
        return [];
      }
    } catch (error, stackTrace) {
      // Log error and stack trace for better debugging
      print('Error getting subscribed creators: $error\n$stackTrace');
      return [];
    }
  }
  Future<Map<String, dynamic>> checkSubscriptionStatus(int creatorId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/subscription-status/$creatorId/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      final data = jsonDecode(response.body);
      return {
        'is_subscribed': data['is_subscribed'] ?? false,
        'subscription_type': data['subscription_type'] ?? 'none',
      };
    } catch (error) {
      print('Error checking subscription status: $error');
      return {
        'error': true,
        'message': 'Error checking subscription status: $error',
        'is_subscribed': false,
        'subscription_type': 'none',
      };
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

  Future<Map<String, dynamic>> subscribeWithPaymentMethod(int creatorId, String paymentMethodId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/subscribe-with-payment-method/$creatorId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({'payment_method_id': paymentMethodId}),
      );
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error subscribing: $error'};
    }
  }
}
