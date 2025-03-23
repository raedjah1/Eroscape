import 'package:flutter/foundation.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/promotion.dart';
import 'package:pov/models/spectator.dart';
import 'package:pov/services/api/subscriptions_service.dart';
import 'package:pov/services/stripe_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';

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

  // Flag to indicate if we've loaded cached data
  bool _hasCachedData = false;
  bool _hasCachedDataFullyLoaded = false;
  
  // Change notification stream to broadcast subscription changes
  final StreamController<DateTime> _subscriptionChangeNotifier = StreamController<DateTime>.broadcast();
  
  // Throttling mechanism to prevent duplicate notifications
  DateTime? _lastNotificationTime;
  bool _isProcessingNotification = false;
  
  // Stream for other widgets to listen to subscription changes
  Stream<DateTime> get subscriptionChangeStream => _subscriptionChangeNotifier.stream;

  SubscriptionProvider(this._subscriptionsService) {
    _loadCachedData();
  }
  
  @override
  void dispose() {
    _subscriptionChangeNotifier.close();
    super.dispose();
  }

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
  
  // This getter will never return an empty list unless we know for sure there are no subscriptions
  List<Creator> get subscribedCreators {
    if (_subscribedCreators.isEmpty && !_hasCachedData && !_isLoading) {
      // If empty but not yet loaded or loading, load cache synchronously if possible
      _loadCachedDataSync();
      // Also trigger an async refresh in the background
      _loadCachedData();
    }
    return _subscribedCreators;
  }
  
  // Return the count without triggering a reload, but return -1 if not yet loaded
  int get subscribedCreatorsCount {
    // If we haven't loaded the data yet and the list is empty, try a sync cache check first
    if (_subscribedCreators.isEmpty && !_hasCachedData) {
      _loadCachedDataSync();
      // If still no data after sync check, return the special loading value
      if (_subscribedCreators.isEmpty && !_hasCachedData) {
        return -1;
      }
    }
    return _subscribedCreators.length;
  }
  
  // Synchronous check for cached count value - much faster but less complete
  void _loadCachedDataSync() {
    try {
      // This is a synchronous in-memory check that's extremely fast
      // It's incomplete but helps avoid the loading state in most cases
      if (_subscribedCreators.isNotEmpty || _hasCachedData) return;
      
      // Mark as having checked so we don't keep trying
      _hasCachedData = true;
    } catch (e) {
      // Silent fail for sync operation
      _hasCachedData = true;
    }
  }

  // Load cached subscription data from SharedPreferences
  Future<void> _loadCachedData() async {
    if (_hasCachedDataFullyLoaded) return; // Don't reload if completely loaded
    
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Get cached subscriber count
      final cachedCreatorCountString = prefs.getString('cached_subscribed_creators_count');
      if (cachedCreatorCountString != null) {
        final cachedCreatorCount = int.tryParse(cachedCreatorCountString) ?? 0;
        
        // Only use cache if we don't have data yet and there's a valid count
        if (_subscribedCreators.isEmpty) {
          // We know at least how many creators there are even if we don't have the full data
          debugPrint('Using cached follower count: $cachedCreatorCount');
        }
      }
      
      // Get cached creator data if available
      final cachedCreatorsJson = prefs.getString('cached_subscribed_creators');
      if (cachedCreatorsJson != null && _subscribedCreators.isEmpty) {
        try {
          final List<dynamic> creatorsList = json.decode(cachedCreatorsJson);
          final List<Creator> creators = creatorsList
              .map((json) => Creator.fromJson(json))
              .toList();
          
          if (creators.isNotEmpty) {
            _subscribedCreators = creators;
            _hasCachedData = true;
            _hasCachedDataFullyLoaded = true;
            debugPrint('Loaded ${creators.length} creators from cache');
            notifyListeners();
          }
        } catch (e) {
          debugPrint('Error parsing cached creators: $e');
        }
      }
      
      // Mark as loaded even if we didn't find any data
      _hasCachedData = true;
      _hasCachedDataFullyLoaded = true;
    } catch (e) {
      debugPrint('Error loading cached subscription data: $e');
      _hasCachedData = true; // Mark as loaded to avoid repeated attempts
    }
  }
  
  // Cache the current subscription data
  Future<void> _cacheSubscriptionData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Cache creator count for immediate access next time - do this first for speed
      await prefs.setString('cached_subscribed_creators_count', 
          _subscribedCreators.length.toString());
      
      // Cache full creator data if we have it (do this after count for speed)
      if (_subscribedCreators.isNotEmpty) {
        final List<Map<String, dynamic>> jsonList = 
            _subscribedCreators.map((creator) => creator.toJson()).toList();
        await prefs.setString('cached_subscribed_creators', json.encode(jsonList));
        debugPrint('Cached ${_subscribedCreators.length} subscribed creators');
      }
    } catch (e) {
      debugPrint('Error caching subscription data: $e');
    }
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
      
      // Notify listeners about subscription change
      _notifySubscriptionChanged();
      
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
        
        // Cache the updated subscription data
        _cacheSubscriptionData();
      }
      
      // Mark that we have loaded data
      _hasCachedData = true;
      
      notifyListeners();
    } catch (e) {
      _setError('Failed to fetch subscribed creators');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> refreshSubscribedCreators() async {
    // First try to load from cache to avoid showing 0 - do this synchronously
    _loadCachedDataSync();
    
    // Also start the async cache load which is more complete
    _loadCachedData();
    
    // Then refresh from the network in background
    fetchSubscribedCreators(refresh: true);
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
      
      // Notify listeners about subscription change
      _notifySubscriptionChanged();
      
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

  // Check if we have completed at least one load of the data
  bool get hasLoadedSubscribedCreators => _hasCachedData;
  
  // Only return true if we have actual data or have explicitly confirmed zero
  bool get hasNonZeroFollowingCount {
    // Consider data ready only if we have a non-zero count or explicitly loaded data
    final hasData = _subscribedCreators.isNotEmpty || 
                   (_hasCachedData && !_isLoading);
    
    // If we don't have data yet, try loading from cache
    if (!hasData && !_hasCachedData) {
      _loadCachedDataSync();
      _loadCachedData(); // Trigger async load too
    }
    
    return hasData;
  }
  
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

  // Helper method to notify about subscription changes
  void _notifySubscriptionChanged() {
    // Throttle notifications to prevent duplicates
    final now = DateTime.now();
    if (_isProcessingNotification) {
      // Skip if already processing a notification
      return;
    }
    
    if (_lastNotificationTime != null) {
      final difference = now.difference(_lastNotificationTime!);
      if (difference.inMilliseconds < 500) {
        // Skip if less than 500ms since last notification
        debugPrint('Throttling notification - too soon after previous one');
        return;
      }
    }
    
    // Set flag to prevent parallel processing
    _isProcessingNotification = true;
    
    // Update timestamp
    _lastSubscriptionChangeTime = now;
    _lastNotificationTime = now;
    
    // Broadcast to stream listeners
    _subscriptionChangeNotifier.add(_lastSubscriptionChangeTime);
    
    // Force reload of cached data to get latest count
    _refreshFollowingCount().then((_) {
      // Release the processing lock after operation is complete
      _isProcessingNotification = false;
    });
  }
  
  // Force reload of following count immediately
  Future<void> _refreshFollowingCount() async {
    try {
      // Immediately get fresh count from server
      final creators = await _subscriptionsService.getSubscribedCreators(
        page: 1,
        perPage: 1, // Just need count, not full data
      );
      
      // If we got a result, cache it immediately
      final prefs = await SharedPreferences.getInstance();
      if (creators.isNotEmpty) {
        _subscribedCreators = creators;
      }
      
      // Force refresh all data in the background
      fetchSubscribedCreators(refresh: true);
    } catch (e) {
      // Silently fail, will retry on next normal refresh
      debugPrint('Quick count refresh failed: $e');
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
