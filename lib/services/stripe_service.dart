import 'dart:convert';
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
      final paymentMethod = await Stripe.instance.createPaymentMethod(
        params: const PaymentMethodParams.card(
          paymentMethodData: PaymentMethodData(),
        ),
      );
      return {'success': true, 'paymentMethod': paymentMethod};
    } catch (e) {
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
}
