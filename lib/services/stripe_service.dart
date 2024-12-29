import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:http/http.dart' as http;
import 'package:pov/themes/constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StripeService {
  static final String _baseUrl = "$apiBaseUrl/payments";

  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  static Future<Map<String, dynamic>> createPaymentMethod() async {
    try {
      // Create setup intent on backend
      final token = await _getToken();
      final setupIntentResponse = await http.post(
        Uri.parse('$_baseUrl/create-setup-intent/'),
        headers: {
          'Authorization': 'Token $token',
        },
      );

      if (setupIntentResponse.statusCode != 200) {
        throw Exception('Failed to create setup intent');
      }

      final setupIntentData = jsonDecode(setupIntentResponse.body);
      final clientSecret = setupIntentData['client_secret'];

      // Initialize payment sheet
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          merchantDisplayName: 'POV',
          setupIntentClientSecret: clientSecret,
          style: ThemeMode.dark,
        ),
      );
      
      // Present payment sheet to user
      await Stripe.instance.presentPaymentSheet();
      
      // Get the setup intent details
      final setupIntent = await Stripe.instance.retrieveSetupIntent(clientSecret);
      
      return {
        'success': true,
        'paymentMethod': setupIntent.paymentMethodId,
      };
    } catch (e) {
      print('Error creating payment method: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> addPaymentMethod(String paymentMethodId) async {
    try {
      final token = await _getToken();
      final response = await http.post(
        Uri.parse('$_baseUrl/add_payment_method/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: jsonEncode({'card_token': paymentMethodId}),
      );

      if (response.statusCode == 200) {
        return {'success': true, 'data': jsonDecode(response.body)};
      } else {
        return {'success': false, 'error': 'Failed to add payment method'};
      }
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<List<Map<String, dynamic>>> getPaymentMethods() async {
    try {
      final token = await _getToken();
      final response = await http.get(
        Uri.parse('$_baseUrl/get-payment-methods/'),
        headers: {
          'Authorization': 'Token $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return (data['payment_methods'] as List).map((json) => {
          'id': json['id'],
          'brand': json['brand'],
          'last4': json['last4'],
          'exp_month': json['exp_month'],
          'exp_year': json['exp_year'],
          'is_default': json['is_default'],
        }).toList();
      } else {
        throw Exception('Failed to load payment methods');
      }
    } catch (e) {
      print('Error getting payment methods: $e');
      return [];
    }
  }

  static Future<Map<String, dynamic>> updateDefaultPaymentMethod(String paymentMethodId) async {
    try {
      final token = await _getToken();
      final response = await http.post(
        Uri.parse('$_baseUrl/update-default-payment-method/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: jsonEncode({'payment_method_id': paymentMethodId}),
      );

      if (response.statusCode == 200) {
        return {'success': true, 'data': jsonDecode(response.body)};
      } else {
        return {'success': false, 'error': 'Failed to update default payment method'};
      }
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> sendTip(double amount, int creatorId, String? commentText) async {
    try {
      final token = await _getToken();
      final response = await http.post(
        Uri.parse('$_baseUrl/send-tip/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: jsonEncode({
          'amount': amount,
          'creator_id': creatorId,
          'comment_text': commentText,
        }),
      );

      if (response.statusCode == 200) {
        return {'success': true, 'data': jsonDecode(response.body)};
      } else {
        return {'success': false, 'error': 'Failed to send tip'};
      }
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> createSubscription(int creatorId) async {
    try {
      final token = await _getToken();
      final response = await http.post(
        Uri.parse('$_baseUrl/create-subscription/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: jsonEncode({
          'creator_id': creatorId,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final clientSecret = data['client_secret'];

        // Confirm the payment if required
        if (data['requires_confirmation']) {
          await Stripe.instance.confirmPayment(
            paymentIntentClientSecret: clientSecret,
          );
        }

        return {'success': true, 'data': data};
      } else {
        return {'success': false, 'error': 'Failed to create subscription'};
      }
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> cancelSubscription(String subscriptionId) async {
    try {
      final token = await _getToken();
      final response = await http.post(
        Uri.parse('$_baseUrl/cancel-subscription/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: jsonEncode({
          'subscription_id': subscriptionId,
        }),
      );

      if (response.statusCode == 200) {
        return {'success': true, 'data': jsonDecode(response.body)};
      } else {
        return {'success': false, 'error': 'Failed to cancel subscription'};
      }
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> deletePaymentMethod(String paymentMethodId) async {
    try {
      final token = await _getToken();
      final response = await http.post(
        Uri.parse('$_baseUrl/delete-payment-method/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: jsonEncode({
          'payment_method_id': paymentMethodId,
        }),
      );

      if (response.statusCode == 200) {
        return {'success': true, 'message': 'Payment method deleted successfully'};
      } else {
        final errorData = jsonDecode(response.body);
        String errorMessage = errorData['error'] ?? 'Failed to delete payment method';
        
        // Handle specific error cases
        if (response.statusCode == 404) {
          errorMessage = 'Payment method not found';
        } else if (response.statusCode == 403) {
          errorMessage = 'You are not authorized to delete this payment method';
        }
        
        return {'success': false, 'error': errorMessage};
      }
    } catch (e) {
      print('Error deleting payment method: $e');
      return {'success': false, 'error': e.toString()};
    }
  }
}
