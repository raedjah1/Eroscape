import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:pov/models/spectator.dart';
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
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'price': newPrice}),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to update price');
      }
    } catch (e) {
      print('Error updating creator price: $e');
      return {
        'error': true,
        'message': 'Failed to update price',
      };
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
        Uri.parse('$baseUrl/subscribed-creators/').replace(queryParameters: {
          'page': page.toString(),
          'per_page': perPage.toString(),
        }),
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
          print('No subscribed creators found for page $page');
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
      print('Subscription status data: $data');
      return {
        'is_subscribed': data['is_subscribed'] ?? false,
        'subscription_type': data['subscription_type'] ?? 'none',
        'end_date': data['end_date'],
        'is_reminded': data['is_reminded'] ?? false,
      };
    } catch (error) {
      print('Error checking subscription status: $error');
      return {
        'error': true,
        'message': 'Error checking subscription status: $error',
        'is_subscribed': false,
        'subscription_type': 'none',
        'is_reminded': false,
      };
    }
  }

  Future<Map<String, dynamic>> unsubscribe(int creatorId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/unsubscribe/$creatorId/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      final responseData = jsonDecode(response.body);
      return {
        ...responseData,
        'end_date': responseData['end_date'],
        'subscriber_count': responseData['subscriber_count'],
      };
    } catch (error) {
      return {'error': true, 'message': 'Error unsubscribing: $error'};
    }
  }

  Future<Map<String, dynamic>> blockUser(int userId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/block-user/$userId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'error': true,
          'message': 'Failed to block user: ${response.statusCode}',
        };
      }
    } catch (error) {
      return {
        'error': true,
        'message': 'Error blocking user: $error',
      };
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

  Future<Map<String, dynamic>> getSubscribers({
    int page = 1,
    String? searchQuery,
  }) async {
    try {
      final queryParams = {
        'page': page.toString(),
        if (searchQuery != null && searchQuery.isNotEmpty)
          'search': searchQuery,
      };

      print('=== Fetching Subscribers ===');
      print('Query parameters: $queryParams');
      
      final uri = Uri.parse('$baseUrl/subscribers/').replace(queryParameters: queryParams);
      print('Request URL: $uri');
      print('Using token: ${apiService.token}');

      final response = await http.get(
        uri,
        headers: {'Authorization': 'Token ${apiService.token}'},
      );

      print('Response status code: ${response.statusCode}');
      print('Raw response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('Decoded response data: $data');
        
        // Handle the paginated response format
        final int totalCount = data['count'] ?? 0;
        final String? nextPage = data['next'];
        final List<dynamic> results = data['results'] ?? [];
        
        print('Total count from response: $totalCount');
        print('Next page URL: $nextPage');
        print('Number of results: ${results.length}');

        if (results.isEmpty) {
          print('No results found in response');
          return {
            'subscribers': <Spectator>[],
            'has_more': false,
            'total_count': 0,
          };
        }

        final subscribers = results.map((item) {
          try {
            print('Processing subscriber item: $item');
            
            // Ensure the item is a Map<String, dynamic>
            if (item is! Map<String, dynamic>) {
              print('Invalid item format: $item');
              return null;
            }

            // Create the spectator data with proper structure
            final Map<String, dynamic> spectatorData = {
              'pk': item['pk'],
              'user': item['user'] is Map ? item['user'] : {
                'pk': item['pk'],
                'username': item['user'],
                'profile_picture_url': item['profile_picture_url'] ?? 'https://res.cloudinary.com/pov/image/upload/v1667553173/defaultPic_s89yno.png',
                'cover_picture_url': item['cover_picture_url'] ?? 'https://res.cloudinary.com/pov/image/upload/v1667553173/defaultPic_s89yno.png',
                'is_spectator': true,
                'is_creator': false,
                'sign_in_method': 'unknown',
                'bio': '',
                'is_verified': false,
              },
              'is_premium': item['is_premium'] ?? false,
              'subscriptions': item['subscriptions'] ?? [],
              'interests': item['interests'] ?? [],
              'liked_visions': item['liked_visions'] ?? [],
              'watch_later': item['watch_later'] ?? [],
              'liked_comments': item['liked_comments'] ?? [],
              'watch_history': item['watch_history'] ?? [],
              'stripe_customer_id': item['stripe_customer_id'],
            };

            print('Transformed spectator data: $spectatorData');
            return Spectator.fromJson(spectatorData);
          } catch (e, stackTrace) {
            print('Error converting subscriber: $e');
            print('Stack trace: $stackTrace');
            print('Problematic data: $item');
            return null;
          }
        }).where((s) => s != null).cast<Spectator>().toList();

        print('Successfully converted ${subscribers.length} subscribers');
        if (subscribers.isNotEmpty) {
          print('First subscriber username: ${subscribers.first.user?.username}');
        }

        return {
          'subscribers': subscribers,
          'has_more': nextPage != null,
          'total_count': totalCount,
        };
      } else {
        print('Error response: ${response.body}');
        throw Exception('Failed to load subscribers: ${response.statusCode}');
      }
    } catch (e, stackTrace) {
      print('=== Error in getSubscribers ===');
      print('Error: $e');
      print('Stack trace: $stackTrace');
      return {
        'error': true,
        'message': 'Failed to load subscribers: $e',
        'subscribers': <Spectator>[],
        'has_more': false,
        'total_count': 0,
      };
    }
  }

  Future<List<Promotion>> getCreatorPromotions(int creatorId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/creator/$creatorId/promotions/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final promotionsData = data['data'] as List;
        return promotionsData.map((promo) => Promotion.fromJson(promo)).toList();
      } else {
        print('Failed to fetch promotions. Status code: ${response.statusCode}');
        return [];
      }
    } catch (error) {
      print('Error getting creator promotions: $error');
      return [];
    }
  }
}
