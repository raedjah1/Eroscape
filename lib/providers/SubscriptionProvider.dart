import 'package:flutter/foundation.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/promotion.dart';
import 'package:pov/services/api/subscriptions_service.dart';
import 'package:pov/services/stripe_service.dart';

enum SubscriptionType {
  free,
  paid,
}

class SubscriptionProvider with ChangeNotifier {
  final SubscriptionsService _subscriptionsService;

  SubscriptionProvider(this._subscriptionsService);

  List<Creator> _subscriptions = [];
  List<Creator> _subscribedCreators = [];
  final Map<int, bool> _subscriptionStatus = {};
  Promotion? _currentPromotion;
  bool _isLoading = false;

  List<Creator> get subscriptions => _subscriptions;
  List<Creator> get subscribedCreators => _subscribedCreators;
  Promotion? get currentPromotion => _currentPromotion;
  bool get isLoading => _isLoading;

  void _setLoading(bool value) {
    _isLoading = value;
    //notifyListeners();
  }

  Future<bool> subscribe(int creatorId, SubscriptionType type) async {
    _setLoading(true);
    final result = await _subscriptionsService.subscribe(creatorId, type);
    _setLoading(false);
    if (!result.containsKey('error')) {
      await fetchSubscriptions();
      return true;
    }
    return false;
  }

  Future<void> fetchSubscriptions() async {
    _setLoading(true);
    _subscriptions = await _subscriptionsService.getSubscriptions();
    _setLoading(false);
    notifyListeners();
  }

  Future<bool> updateCreatorPrice(double newPrice) async {
    _setLoading(true);
    final result = await _subscriptionsService.updateCreatorPrice(newPrice);
    _setLoading(false);
    if (!result.containsKey('error')) {
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> fetchSubscribedCreators() async {
    _setLoading(true);
    _subscribedCreators = await _subscriptionsService.getSubscribedCreators();
    _setLoading(false);
    notifyListeners();
  }

  Future<Map<String, dynamic>> checkSubscriptionStatus(int creatorId) async {
    if (!_subscriptionStatus.containsKey(creatorId)) {
      _setLoading(true);
      final result = await _subscriptionsService.checkSubscriptionStatus(creatorId);
      _setLoading(false);
      if (!result.containsKey('error')) {
        _subscriptionStatus[creatorId] = result['is_subscribed'] ?? false;
        notifyListeners();
      }
      return result;
    }
    return {
      'is_subscribed': _subscriptionStatus[creatorId] ?? false,
      'subscription_type': 'none'
    };
  }

  Future<bool> unsubscribe(int creatorId) async {
    _setLoading(true);
    final result = await _subscriptionsService.unsubscribe(creatorId);
    _setLoading(false);
    if (!result.containsKey('error')) {
      _subscriptions.removeWhere((creator) => creator.pk == creatorId);
      _subscribedCreators.removeWhere((creator) => creator.pk == creatorId);
      _subscriptionStatus[creatorId] = false;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> createPromotion(Map<String, dynamic> promotionData) async {
    _setLoading(true);
    try {
      _currentPromotion = await _subscriptionsService.createPromotion(promotionData);
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setLoading(false);
      print('Error creating promotion: $e');
      return false;
    }
  }

  Future<bool> deletePromotion(int promotionId) async {
    _setLoading(true);
    final result = await _subscriptionsService.deletePromotion(promotionId);
    _setLoading(false);
    if (result) {
      _currentPromotion = null;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> refreshAllData() async {
    _setLoading(true);
    await Future.wait([
      fetchSubscriptions(),
      fetchSubscribedCreators(),
    ]);
    _setLoading(false);
  }

  Future<bool> subscribeWithPaymentMethod(int creatorId, String paymentMethodId) async {
    _setLoading(true);
    final result = await _subscriptionsService.subscribeWithPaymentMethod(creatorId, paymentMethodId);
    _setLoading(false);
    if (!result.containsKey('error')) {
      await fetchSubscriptions();
      return true;
    }
    return false;
  }

  Future<bool> sendTip(double amount, int creatorId, String? commentText) async {
    _setLoading(true);
    final result = await StripeService.sendTip(amount, creatorId, commentText);
    _setLoading(false);
    if (result['success']) {
      notifyListeners();
      return true;
    }
    return false;
  }
}
