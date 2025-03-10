import 'package:flutter/foundation.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/promotion.dart';
import 'package:pov/models/spectator.dart';
import 'package:pov/services/api/subscriptions_service.dart';
import 'package:pov/services/stripe_service.dart';

enum SubscriptionType {
  free,
  paid,
}

class SubscriptionError implements Exception {
  final String message;
  SubscriptionError(this.message);
}

class PaymentError implements Exception {
  final String message;
  PaymentError(this.message);
}

class NetworkError implements Exception {
  final String message;
  NetworkError(this.message);
}

class SubscriptionProvider with ChangeNotifier {
  final SubscriptionsService _subscriptionsService;
  final Map<int, DateTime?> _subscriptionEndDates = {};
  final Map<int, bool> _reminderStatus = {};
  
  // Add a timestamp that changes whenever subscriptions change
  DateTime _lastSubscriptionChangeTime = DateTime.now();

  SubscriptionProvider(this._subscriptionsService);

  List<Creator> _subscriptions = [];
  List<Creator> _subscribedCreators = [];
  final Map<int, bool> _subscriptionStatus = {};
  final Map<int, SubscriptionType> _subscriptionTypes = {};
  Promotion? _currentPromotion;
  bool _isLoading = false;
  String? _error;
  bool _hasMoreSubscribedCreators = true;
  int _currentPage = 1;
  static const int _perPage = 10;

  List<Creator> get subscriptions => _subscriptions;
  List<Creator> get subscribedCreators => _subscribedCreators;
  Promotion? get currentPromotion => _currentPromotion;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasMoreSubscribedCreators => _hasMoreSubscribedCreators;
  int get currentPage => _currentPage;
  
  // Getter for the last subscription change time
  DateTime get lastSubscriptionChangeTime => _lastSubscriptionChangeTime;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? error) {
    _error = error;
    notifyListeners();
  }

  bool isSubscribedToCreator(int creatorId) {
    return _subscriptionStatus[creatorId] ?? false;
  }

  SubscriptionType getSubscriptionType(int creatorId) {
    return _subscriptionTypes[creatorId] ?? SubscriptionType.free;
  }

  void updateSubscriptionType(int creatorId, SubscriptionType type) {
    _subscriptionTypes[creatorId] = type;
    notifyListeners();
  }

  Future<bool> subscribe(int creatorId, SubscriptionType type) async {
    try {
      _setLoading(true);
      _setError(null);

      final result = await _subscriptionsService.subscribe(creatorId, type);
      print('Subscription result: $result');
      if (result.containsKey('error')) {
        throw SubscriptionError(result['message'] ?? 'Subscription failed');
      }

      _subscriptionStatus[creatorId] = true;
      _subscriptionTypes[creatorId] = type;
      
      // Update the timestamp when subscription changes
      _lastSubscriptionChangeTime = DateTime.now();
      
      await fetchSubscriptions();
      return true;
    } on SubscriptionError catch (e) {
      _setError(e.message);
      return false;
    } catch (e) {
      _setError('An unexpected error occurred');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> fetchSubscriptions() async {
    try {
      _setLoading(true);
      _setError(null);
      _subscriptions = await _subscriptionsService.getSubscriptions();
    } catch (e) {
      _setError('Failed to fetch subscriptions');
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updateCreatorPrice(double newPrice) async {
    try {
      _setLoading(true);
      _setError(null);

      final result = await _subscriptionsService.updateCreatorPrice(newPrice);
      if (result.containsKey('error')) {
        throw SubscriptionError(result['message'] ?? 'Failed to update price');
      }

      notifyListeners();
      return true;
    } catch (e) {
      _setError(e is SubscriptionError ? e.message : 'Failed to update price');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> fetchSubscribedCreators({bool refresh = false}) async {
    if (!refresh && _isLoading) return;
    if (refresh) {
      _currentPage = 1;
      _hasMoreSubscribedCreators = true;
      _subscribedCreators = [];
    }
    if (!_hasMoreSubscribedCreators && !refresh) return;

    try {
      _setLoading(true);
      _setError(null);

      final creators = await _subscriptionsService.getSubscribedCreators(
        page: _currentPage,
        perPage: _perPage,
      );

      if (creators.isEmpty) {
        _hasMoreSubscribedCreators = false;
      } else {
        if (refresh) {
          _subscribedCreators = creators;
        } else {
          _subscribedCreators.addAll(creators);
        }
        _currentPage++;
      }
      notifyListeners();
    } catch (e) {
      _setError('Failed to fetch subscribed creators');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> refreshSubscribedCreators() async {
    await fetchSubscribedCreators(refresh: true);
  }

  DateTime? getSubscriptionEndDate(int creatorId) {
    return _subscriptionEndDates[creatorId];
  }

  void updateSubscriptionEndDate(int creatorId, DateTime? endDate) {
    if (endDate != null) {
      _subscriptionEndDates[creatorId] = endDate;
    } else {
      _subscriptionEndDates.remove(creatorId);
    }
    notifyListeners();
  }

  bool hasReminderEnabled(int creatorId) => _reminderStatus[creatorId] ?? false;

  void updateReminderStatus(int creatorId, bool isReminded) {
    _reminderStatus[creatorId] = isReminded;
    notifyListeners();
  }

  Future<Map<String, dynamic>> checkSubscriptionStatus(int creatorId) async {
    try {
      _setLoading(true);
      _setError(null);

      final result = await _subscriptionsService.checkSubscriptionStatus(creatorId);
      if (result.containsKey('error')) {
        throw SubscriptionError(result['message'] ?? 'Failed to check status');
      }

      _subscriptionStatus[creatorId] = result['is_subscribed'] ?? false;
      if (result['subscription_type'] == 'paid') {
        _subscriptionTypes[creatorId] = SubscriptionType.paid;
      } else if (result['subscription_type'] == 'free') {
        _subscriptionTypes[creatorId] = SubscriptionType.free;
      } else {
        _subscriptionTypes[creatorId] = SubscriptionType.free;
      }
      if (result['end_date'] != null) {
        _subscriptionEndDates[creatorId] = DateTime.parse(result['end_date']);
      } else {
        _subscriptionEndDates.remove(creatorId);
      }
      
      _reminderStatus[creatorId] = result['is_reminded'] ?? false;
      
      notifyListeners();
      return result;
    } catch (e) {
      _setError(e is SubscriptionError ? e.message : 'Failed to check subscription status');
      return {
        'error': true,
        'is_subscribed': false,
        'subscription_type': 'none',
        'is_reminded': false
      };
    } finally {
      _setLoading(false);
    }
  }

  Future<Map<String, dynamic>> unsubscribe(int creatorId) async {
    try {
      _setLoading(true);
      _setError(null);

      final result = await _subscriptionsService.unsubscribe(creatorId);
      if (result.containsKey('error')) {
        throw SubscriptionError(result['message'] ?? 'Failed to unsubscribe');
      }

      _subscriptions.removeWhere((creator) => creator.pk == creatorId);
      _subscribedCreators.removeWhere((creator) => creator.pk == creatorId);
      _subscriptionStatus[creatorId] = false;
      
      if (result['end_date'] != null) {
        _subscriptionEndDates[creatorId] = DateTime.parse(result['end_date']);
      } else {
        _subscriptionEndDates.remove(creatorId);
      }
      
      // Update the timestamp when subscription changes
      _lastSubscriptionChangeTime = DateTime.now();
      
      notifyListeners();
      return {
        'success': true,
        'end_date': result['end_date'],
        'subscriber_count': result['subscriber_count'],
      };
    } catch (e) {
      _setError(e is SubscriptionError ? e.message : 'Failed to unsubscribe');
      return {'success': false, 'error': e.toString()};
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> createPromotion(Map<String, dynamic> promotionData) async {
    try {
      _setLoading(true);
      _setError(null);
      _currentPromotion =
          await _subscriptionsService.createPromotion(promotionData);
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Failed to create promotion');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> deletePromotion(int promotionId) async {
    try {
      _setLoading(true);
      _setError(null);

      final result = await _subscriptionsService.deletePromotion(promotionId);
      if (!result) {
        throw SubscriptionError('Failed to delete promotion');
      }

      _currentPromotion = null;
      notifyListeners();
      return true;
    } catch (e) {
      _setError(
          e is SubscriptionError ? e.message : 'Failed to delete promotion');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> refreshAllData() async {
    try {
      _setLoading(true);
      _setError(null);
      await Future.wait([
        fetchSubscriptions(),
        fetchSubscribedCreators(),
      ]);
    } catch (e) {
      _setError('Failed to refresh data');
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> subscribeWithPaymentMethod(
      int creatorId, String paymentMethodId) async {
    try {
      _setLoading(true);
      _setError(null);

      final result = await _subscriptionsService.subscribeWithPaymentMethod(
          creatorId, paymentMethodId);
      if (result.containsKey('error')) {
        throw PaymentError(result['message'] ?? 'Payment failed');
      }

      await fetchSubscriptions();
      return true;
    } catch (e) {
      _setError(e is PaymentError ? e.message : 'Payment failed');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> sendTip(
      double amount, int creatorId, String? commentText) async {
    try {
      _setLoading(true);
      _setError(null);

      final result =
          await StripeService.sendTip(amount, creatorId, commentText);
      if (!result['success']) {
        throw PaymentError(result['message'] ?? 'Failed to send tip');
      }

      notifyListeners();
      return true;
    } catch (e) {
      _setError(e is PaymentError ? e.message : 'Failed to send tip');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<SubscriberResult> getSubscribers({
    int page = 1,
    String? searchQuery,
  }) async {
    try {
      final result = await _subscriptionsService.getSubscribers(
        page: page,
        searchQuery: searchQuery,
      );

      if (result['error'] == true) {
        throw Exception(result['message'] ?? 'Failed to load subscribers');
      }

      final List<Spectator> subscribers = (result['subscribers'] as List<Spectator>);
      final bool hasMore = result['has_more'] as bool;

      return SubscriberResult(
        subscribers: subscribers,
        hasMore: hasMore,
      );
    } catch (e) {
      throw Exception('Failed to load subscribers: $e');
    }
  }

  Future<List<Promotion>> getCreatorPromotions(int creatorId) async {
    try {
      return await _subscriptionsService.getCreatorPromotions(creatorId);
    } catch (e) {
      print('Error fetching creator promotions: $e');
      return [];
    }
  }
}

class SubscriberResult {
  final List<Spectator> subscribers;
  final bool hasMore;

  SubscriberResult({
    required this.subscribers,
    required this.hasMore,
  });
}
