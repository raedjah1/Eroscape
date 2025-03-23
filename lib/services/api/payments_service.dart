import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:pov/models/payment_method.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:pov/themes/constants.dart';
import '../../../models/tip.dart';
import 'package:flutter/foundation.dart';
import 'package:pov/utils/input_sanitizer.dart';

class PaymentService {
  final APIIntegrationService apiService;
  PaymentService(this.apiService);
  final String baseUrl = '${apiBaseUrl}payments';

  Future<Map<String, dynamic>> getCreditBalance() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/credits/balance/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
        },
      );
      final data = jsonDecode(response.body);
      if (data['error'] != null) {
        throw Exception(data['error']);
      }
      return {
        'balance': data['balance'] ?? 0,
        'topup_balance': data['topup_balance'] ?? 0,
        'topup_expiry_date': data['topup_expiry_date'],
      };
    } catch (error) {
      print('Error getting credit balance: $error');
      rethrow;
    }
  }

  Future<Tip> sendTip({
    required int amount,
    required int creatorId,
    required int visionId,
    String? commentText,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/send-tip/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({
          'amount': amount,
          'creator_id': creatorId,
          'vision_id': visionId,
          if (commentText != null) 'comment_text': (InputSanitizer.sanitizeText(commentText) ?? commentText),
        }),
      );
      final data = jsonDecode(response.body);
      if (data['error'] == true) {
        throw Exception(data['message']);
      }
      return Tip.fromJson(data['tip']);
    } catch (error) {
      print('Error sending tip: $error');
      rethrow;
    }
  }

  Future<String> addPaymentMethod(String cardToken) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/add_payment_method/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({'card_token': cardToken}),
      );
      final data = jsonDecode(response.body);
      if (data['error'] == true) {
        throw Exception(data['message']);
      }
      return data['customer_id'];
    } catch (error) {
      print('Error adding payment method: $error');
      rethrow;
    }
  }

  Future<List<UserPaymentMethod>> getPaymentMethods() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/get-payment-methods/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
        },
      );
      final data = jsonDecode(response.body);
      if (data['error'] != null) {
        throw Exception(data['error']);
      }
      return (data['payment_methods'] as List).map((method) {
        CardType cardType;
        switch (method['brand'].toLowerCase()) {
          case 'visa':
            cardType = CardType.visa;
            break;
          case 'mastercard':
            cardType = CardType.mastercard;
            break;
          default:
            cardType = CardType.other;
        }
        return UserPaymentMethod(
          id: method['id'],
          lastFourDigits: method['last4'],
          name: '${method['brand']} ****${method['last4']}',
          cardType: cardType,
        );
      }).toList();
    } catch (error) {
      print('Error getting payment methods: $error');
      rethrow;
    }
  }

  Future<void> updateDefaultPaymentMethod(String paymentMethodId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/update-default-payment-method/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({'payment_method_id': paymentMethodId}),
      );
      final data = jsonDecode(response.body);
      if (data['error'] == true) {
        throw Exception(data['message']);
      }
    } catch (error) {
      print('Error updating default payment method: $error');
      rethrow;
    }
  }


  Future<Map<String, dynamic>> getCreatorBalance() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/get-creator-balance/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
        },
      );
      final data = jsonDecode(response.body);
      if (data['error'] != null) {
        throw Exception(data['error']);
      }
      return {
        'available': data['available'] ?? 0.0,
        'pending': data['pending'] ?? 0.0,
      };
    } catch (error) {
      print('Error getting creator balance: $error');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> withdrawEarnings(double amount) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/withdraw/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({'amount': amount}),
      );
      final data = jsonDecode(response.body);
      if (data['error'] != null) {
        throw Exception(data['error']);
      }
      return data;
    } catch (error) {
      print('Error withdrawing earnings: $error');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> enableMonetization() async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/enable-monetization/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      final data = jsonDecode(response.body);
      if (data['error'] != null) {
        throw Exception(data['error']);
      }
      return data;
    } catch (error) {
      print('Error enabling monetization: $error');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> checkMonetizationStatus() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/check-monetization-status/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
        },
      );
      final data = jsonDecode(response.body);
      if (data['error'] != null) {
        throw Exception(data['error']);
      }
      return data;
    } catch (error) {
      print('Error checking monetization status: $error');
      rethrow;
    }
  }

  // Update RevenueCat UUID on the backend
  Future<Map<String, dynamic>> updateRevenueCatUuid(String appUserId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/update-revenuecat-uuid/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({
          'revenuecat_uuid': appUserId,
        }),
      );
      final data = jsonDecode(response.body);
      if (data['error'] != null) {
        throw Exception(data['error']);
      }
      return data;
    } catch (error) {
      print('Error updating RevenueCat UUID: $error');
      return {'success': false, 'error': error.toString()};
    }
  }

  // Get user subscription details including pending downgrade information
  Future<Map<String, dynamic>> getUserSubscription() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/credits/subscription/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
        },
      );
      
      if (response.statusCode != 200) {
        print('Error fetching subscription: Status ${response.statusCode}');
        return {'error': 'Failed to fetch subscription details'};
      }
      
      final data = jsonDecode(response.body);
      print('Subscription data from backend: $data');
      
      if (data['error'] != null) {
        throw Exception(data['error']);
      }
      
      return data;
    } catch (error) {
      print('Error getting subscription details: $error');
      return {'error': error.toString()};
    }
  }
  
  // Get Stripe dashboard URL for creator
  Future<Map<String, dynamic>> getStripeDashboardUrl() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/stripe-dashboard-url/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
        },
      );
      
      final data = jsonDecode(response.body);
      if (response.statusCode != 200) {
        print('Error fetching Stripe dashboard URL: ${data['error']}');
        throw Exception(data['error'] ?? 'Failed to get Stripe dashboard URL');
      }
      
      if (data['error'] != null) {
        throw Exception(data['error']);
      }
      
      return data;
    } catch (error) {
      print('Error getting Stripe dashboard URL: $error');
      rethrow;
    }
  }
}
