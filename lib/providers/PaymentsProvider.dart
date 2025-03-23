import 'package:flutter/foundation.dart';
import 'package:pov/models/payment_method.dart';
import 'package:pov/models/tip.dart';
import 'package:pov/services/api/payments_service.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/scheduler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';

class PaymentsProvider with ChangeNotifier {
  final PaymentService _paymentService;

  List<UserPaymentMethod> _paymentMethods = [];
  bool _isLoading = false;
  double _availableBalance = 0.0;
  double _pendingBalance = 0.0;
  String _monetizationStatus = 'inactive';
  bool _canAcceptPayments = false;
  int _creditBalance = 0;
  int _topupBalance = 0;
  DateTime? _topupExpiryDate;
  String? _currentSubscriptionTier;
  String? _pendingDowngradeTier;
  CustomerInfo? _customerInfo;
  int? _currentTierCreditsPerMonth;
  int? _pendingCreditsPerMonth;
  DateTime? _pendingChangeDate;
  bool _hasPendingDowngrade = false;
  bool _willRenew = true;

  List<UserPaymentMethod> get paymentMethods => _paymentMethods;
  bool get isLoading => _isLoading;
  double get availableBalance => _availableBalance;
  double get pendingBalance => _pendingBalance;
  String get monetizationStatus => _monetizationStatus;
  bool get canAcceptPayments => _canAcceptPayments;
  int get creditBalance => _creditBalance;
  int get topupBalance => _topupBalance;
  DateTime? get topupExpiryDate => _topupExpiryDate;
  String? get currentSubscriptionTier => _currentSubscriptionTier;
  String? get pendingDowngradeTier => _pendingDowngradeTier;
  CustomerInfo? get customerInfo => _customerInfo;
  int? get currentTierCreditsPerMonth => _currentTierCreditsPerMonth;
  int? get pendingCreditsPerMonth => _pendingCreditsPerMonth;
  DateTime? get pendingChangeDate => _pendingChangeDate;
  bool get hasPendingDowngrade => _hasPendingDowngrade;
  bool get willRenew => _willRenew;

  PaymentsProvider(this._paymentService) {
    initializePurchases();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<void> initializePurchases() async {
    await Purchases.setLogLevel(LogLevel.debug);
    
    try {
      // Try to identify the user immediately on initialization
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('user_id');
      
      if (userId != null) {
        final userIdString = 'user_$userId';
        print('Initializing RevenueCat with user ID: $userIdString');
        
        try {
          await Purchases.logIn(userIdString);
          print('Successfully logged in to RevenueCat with user ID: $userIdString');
        } catch (e) {
          print('Error logging in to RevenueCat during initialization: $e');
        }
      } else {
        print('No user ID found during initialization, using anonymous ID');
      }
    } catch (e) {
      print('Error during RevenueCat user identification: $e');
    }
    
    await refreshPurchaserInfo();
  }

  Future<void> refreshPurchaserInfo() async {
    try {
      _customerInfo = await Purchases.getCustomerInfo();
      _willRenew = true; // Default to true unless proven otherwise

      // Print all entitlements for debugging
      if (_customerInfo != null) {
        print('--- Customer Info ---');
        print('Original App User ID: ${_customerInfo!.originalAppUserId}');
        print('First Seen: ${_customerInfo!.firstSeen}');
        print('Latest Expiration Date: ${_customerInfo!.latestExpirationDate}');
        
        // Print active entitlements
        print('--- Active Entitlements ---');
        if (_customerInfo!.entitlements.active.isEmpty) {
          print('No active entitlements');
        } else {
          _customerInfo!.entitlements.active.forEach((identifier, entitlement) {
            print('Entitlement: $identifier');
            print('  Product ID: ${entitlement.productIdentifier}');
            print('  Will Renew: ${entitlement.willRenew}');
            print('  Period Type: ${entitlement.periodType}');
            print('  Latest Purchase Date: ${entitlement.latestPurchaseDate}');
            print('  Expiration Date: ${entitlement.expirationDate}');
          });
        }
        
        // Print all non-subscription purchases
        print('--- Non-Subscription Purchases ---');
        if (_customerInfo!.nonSubscriptionTransactions.isEmpty) {
          print('No non-subscription purchases');
        } else {
          for (var transaction in _customerInfo!.nonSubscriptionTransactions) {
            print('Product ID: ${transaction.productIdentifier}');
            print('  Purchase Date: ${transaction.purchaseDate}');
          }
        }
      }
      
      // Extract current subscription tier from active entitlements
      _currentSubscriptionTier = null;
      _currentTierCreditsPerMonth = null;
      
      if (_customerInfo != null && _customerInfo!.entitlements.active.isNotEmpty) {
        // Look for subscription entitlements
        for (final entitlement in _customerInfo!.entitlements.active.values) {
          print('Active entitlement: ${entitlement.identifier}, Product: ${entitlement.productIdentifier}');
          
          // Check if the entitlement will renew
          _willRenew = entitlement.willRenew;
          print('Will renew: $_willRenew');
          
          // Use productIdentifier instead of the entitlement identifier
          // The productIdentifier corresponds to storeProduct.identifier in a Package object
          if (entitlement.productIdentifier.contains('subscription')) {
            _currentSubscriptionTier = entitlement.productIdentifier;
            
            // Try multiple approaches to extract credit amount from the subscription
            
            // 1. First try to extract from product identifier with underscore pattern
            RegExp creditRegex1 = RegExp(r'(\d+)_credit');
            final match1 = creditRegex1.firstMatch(entitlement.productIdentifier);
            
            // 2. Try to extract from product identifier with any digit pattern
            RegExp creditRegex2 = RegExp(r'(\d+)');
            final match2 = creditRegex2.firstMatch(entitlement.productIdentifier);
            
            // Use the first successful match
            if (match1 != null && match1.groupCount >= 1) {
              _currentTierCreditsPerMonth = int.parse(match1.group(1) ?? '0');
              print('Credits parsed from product ID (pattern 1): $_currentTierCreditsPerMonth');
            } else if (match2 != null && match2.groupCount >= 1) {
              _currentTierCreditsPerMonth = int.parse(match2.group(1) ?? '0');
              print('Credits parsed from product ID (pattern 2): $_currentTierCreditsPerMonth');
            } else {
              print('WARNING: Unable to parse credit amount from subscription: ${entitlement.productIdentifier}');
            }
            
            break;
          }
        }
      }
      
      // Check for pending downgrade from backend instead of using RevenueCat's willRenew flag
      await checkPendingDowngrade();
      
      await fetchCreditBalance(); // Fetch latest balance from backend
      notifyListeners();
    } catch (e) {
      print('Error refreshing purchaser info: $e');
    }
  }

  Future<void> checkPendingDowngrade() async {
    try {
      // Reset pending downgrade information
      _pendingDowngradeTier = null;
      _pendingCreditsPerMonth = null;
      _pendingChangeDate = null;
      _hasPendingDowngrade = false;
      
      // Check if there's an active subscription first
      if (_currentSubscriptionTier == null) {
        return; // No current subscription, so can't have a pending downgrade
      }
      
      final response = await _paymentService.getUserSubscription();
      print('Subscription response from backend: $response');
      
      // Check if the response contains pending change info
      if (response != null && 
          response['has_pending_change'] == true && 
          response['pending_product_id'] != null) {
        
        _pendingDowngradeTier = response['pending_product_id'];
        _pendingCreditsPerMonth = response['pending_credits_per_month'];
        
        if (response['pending_change_date'] != null) {
          _pendingChangeDate = DateTime.parse(response['pending_change_date']);
        }
        
        // Determine if it's a downgrade by comparing credits
        if (_pendingCreditsPerMonth != null && 
            _currentTierCreditsPerMonth != null && 
            _pendingCreditsPerMonth! < _currentTierCreditsPerMonth!) {
          _hasPendingDowngrade = true;
          print('Detected pending downgrade from $_currentTierCreditsPerMonth to $_pendingCreditsPerMonth credits, effective on ${_pendingChangeDate?.toIso8601String()}');
        }
      }
    } catch (e) {
      print('Error checking pending downgrade: $e');
    }
  }

  Future<void> fetchCreditBalance() async {
    try {
      final balanceData = await _paymentService.getCreditBalance();
      print('Credit balance: $balanceData');
      _creditBalance = balanceData['balance'];
      _topupBalance = balanceData['topup_balance'];
      
      // Parse topup expiry date if available
      if (balanceData['topup_expiry_date'] != null) {
        _topupExpiryDate = DateTime.parse(balanceData['topup_expiry_date']);
      } else {
        _topupExpiryDate = null;
      }
      
      notifyListeners();
    } catch (e) {
      print('Error fetching credit balance: $e');
    }
  }

  Future<void> refreshCreditBalance() async {
    await fetchCreditBalance();
  }

  // Method to ensure RevenueCat user ID is synced with backend
  Future<bool> syncRevenueCatUserId() async {
    try {
      // Set loading state without notifying during initialization
      _isLoading = true;
      
      // Get the user ID from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('user_id');
      
      if (userId == null) {
        print('No user ID found in SharedPreferences');
        _isLoading = false;
        return false;
      }
      
      // Convert userId to string and use as RevenueCat ID
      final userIdString = 'user_$userId';
      print('Setting RevenueCat user ID: $userIdString');
      
      // Log in to RevenueCat with the user ID
      try {
        await Purchases.logIn(userIdString);
        print('Successfully logged in to RevenueCat with user ID: $userIdString');
      } catch (e) {
        print('Error logging in to RevenueCat: $e');
        // Continue with sync even if login fails - may be using anonymous ID
      }
      
      // Get the current RevenueCat app user ID after login attempt
      final appUserId = await Purchases.appUserID;
      print('RevenueCat App User ID: $appUserId');
      
      // Send the app user ID to backend
      final response = await _paymentService.updateRevenueCatUuid(appUserId);
      print('Backend sync response: $response');
      
      // Reset loading state and notify listeners safely
      _isLoading = false;
      // Only notify if we're not in the build phase
      if (WidgetsBinding.instance.schedulerPhase != SchedulerPhase.persistentCallbacks) {
        notifyListeners();
      }
      
      return response['success'] == true;
    } catch (e) {
      print('Error syncing RevenueCat user ID: $e');
      _isLoading = false;
      return false;
    }
  }

  Future<Map<String, dynamic>> purchasePackage(Package package) async {
    try {
      _setLoading(true);
      
      // First sync the RevenueCat user ID with backend
      final syncSuccess = await syncRevenueCatUserId();
      if (!syncSuccess) {
        print('Failed to sync RevenueCat user ID with backend');
        // Do not continue with purchase if sync fails - critical for webhook handling
        return {
          'success': false,
          'error_type': 'sync_failed',
          'message': 'Failed to sync RevenueCat user ID with backend'
        };
      }
      
      _customerInfo = await Purchases.purchasePackage(package);
      await fetchCreditBalance(); // Refresh balance after purchase
      return {'success': true};
    } catch (e) {
      print('Error purchasing package: $e');
      
      // Check if the error is a user cancellation
      if (e is PlatformException) {
        if (e.code == '1' && e.details is Map && (e.details as Map)['userCancelled'] == true) {
          return {
            'success': false,
            'error_type': 'user_cancelled',
            'message': 'Purchase was cancelled by user'
          };
        }
      }
      
      // For any other error
      return {
        'success': false,
        'error_type': 'purchase_failed',
        'message': e.toString()
      };
    } finally {
      _setLoading(false);
    }
  }

  Future<Map<String, dynamic>> restorePurchases() async {
    try {
      _setLoading(true);
      _customerInfo = await Purchases.restorePurchases();
      await fetchCreditBalance();
      return {'success': true};
    } catch (e) {
      print('Error restoring purchases: $e');
      return {
        'success': false,
        'error_type': 'restore_failed',
        'message': e.toString()
      };
    } finally {
      _setLoading(false);
    }
  }

  Future<Tip> sendTip({
    required int amount,
    required int creatorId,
    required int visionId,
    String? commentText,
  }) async {
    _setLoading(true);
    try {
      final tip = await _paymentService.sendTip(
        amount: amount,
        creatorId: creatorId,
        visionId: visionId,
        commentText: commentText,
      );
      
      await fetchCreditBalance(); // Refresh balance after sending tip
      notifyListeners();
      return tip;
    } catch (e) {
      if (kDebugMode) {
        print('Error sending tip: $e');
      }
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> addPaymentMethod(String cardToken) async {
    _setLoading(true);
    try {
      await _paymentService.addPaymentMethod(cardToken);
      await fetchPaymentMethods();
    } catch (e) {
      print('Error adding payment method: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> fetchPaymentMethods() async {
    _setLoading(true);
    try {
      _paymentMethods = await _paymentService.getPaymentMethods();
      if (_paymentMethods.isNotEmpty) {
        // Select the first payment method by default
        _paymentMethods[0] = UserPaymentMethod(
          id: _paymentMethods[0].id,
          lastFourDigits: _paymentMethods[0].lastFourDigits,
          name: _paymentMethods[0].name,
          cardType: _paymentMethods[0].cardType,
          isSelected: true,
        );
      }
      notifyListeners();
    } catch (e) {
      print('Error fetching payment methods: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> selectPaymentMethod(UserPaymentMethod method) async {
    _setLoading(true);
    try {
      // Update Stripe's default payment method
      await _paymentService.updateDefaultPaymentMethod(method.id);

      // Update local list
      _paymentMethods = _paymentMethods
          .map((m) => UserPaymentMethod(
              id: m.id,
              lastFourDigits: m.lastFourDigits,
              name: m.name,
              cardType: m.cardType,
              isSelected: m.id == method.id))
          .toList();
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error selecting payment method: $e');
      }
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Method to manually trigger a refresh of all data
  Future<void> refreshAllData() async {
    _setLoading(true);
    await fetchPaymentMethods();
    _setLoading(false);
  }

  Future<void> fetchCreatorBalance() async {
    _setLoading(true);
    try {
      final balanceData = await _paymentService.getCreatorBalance();
      print('Balance data: $balanceData');
      _availableBalance = (balanceData['available'] is int) 
          ? (balanceData['available'] as int).toDouble()
          : (balanceData['available'] as num).toDouble();
      _pendingBalance = (balanceData['pending'] is int)
          ? (balanceData['pending'] as int).toDouble()
          : (balanceData['pending'] as num).toDouble();
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching creator balance: $e');
      }
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<Map<String, dynamic>> withdrawEarnings(double amount) async {
    _setLoading(true);
    try {
      final response = await _paymentService.withdrawEarnings(amount);
      await fetchCreatorBalance(); // Refresh balance after withdrawal
      
      // Return all data from response, including dashboard_url if present
      return response;
    } catch (e) {
      if (kDebugMode) {
        print('Error withdrawing earnings: $e');
      }
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<Map<String, dynamic>> enableMonetization() async {
    _setLoading(true);
    try {
      final response = await _paymentService.enableMonetization();
      await checkMonetizationStatus(); // Refresh status after enabling
      return response;
    } catch (e) {
      if (kDebugMode) {
        print('Error enabling monetization: $e');
      }
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> checkMonetizationStatus() async {
    _setLoading(true);
    try {
      final status = await _paymentService.checkMonetizationStatus();
      _monetizationStatus = status['monetization_status'] ?? 'inactive';
      _canAcceptPayments = status['can_accept_payments'] ?? false;
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error checking monetization status: $e');
      }
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<Map<String, dynamic>> cancelSubscription() async {
    try {
      _setLoading(true);
      
      // First check if the user already has a pending cancellation
      if (!_willRenew) {
        return {
          'success': false,
          'error_type': 'already_cancelled',
          'message': 'Your subscription is already set to cancel at the end of the current billing period'
        };
      }
      
      // Check if CustomerInfo is available
      if (_customerInfo == null) {
        return {
          'success': false,
          'error_type': 'no_customer_info',
          'message': 'Unable to retrieve subscription information'
        };
      }
      
      // Get the management URL from customer info
      final managementURL = _customerInfo!.managementURL;
      
      if (managementURL == null || managementURL.isEmpty) {
        return {
          'success': false,
          'error_type': 'no_management_url',
          'message': 'No management URL found for your subscription'
        };
      }
      
      // Return success with the URL so the UI can open it
      return {
        'success': true,
        'management_url': managementURL,
        'message': 'Please use the App Store to manage your subscription',
        'requires_store_management': true
      };
    } catch (e) {
      print('Error getting subscription management URL: $e');
      return {
        'success': false,
        'error_type': 'management_failed',
        'message': e.toString()
      };
    } finally {
      _setLoading(false);
    }
  }

  // Add method to renew a subscription that was previously cancelled
  Future<Map<String, dynamic>> renewSubscription() async {
    try {
      _setLoading(true);
      
      // Check if the subscription is actually set to not renew
      if (_willRenew) {
        return {
          'success': false,
          'error_type': 'not_cancelled',
          'message': 'Your subscription is already set to renew'
        };
      }
      
      // For RevenueCat, the most reliable way to reactivate a cancelled subscription
      // is to purchase it again. We'll inform the user that they need to tap on
      // their current subscription package to renew it.
      
      return {
        'success': true,
        'requires_repurchase': true,
        'message': 'Please tap on your current subscription package to renew it'
      };
    } catch (e) {
      print('Error preparing subscription renewal: $e');
      return {
        'success': false,
        'error_type': 'renewal_failed',
        'message': e.toString()
      };
    } finally {
      _setLoading(false);
    }
  }

  // Method to get the Stripe dashboard URL for creators
  Future<Map<String, dynamic>> getStripeDashboardUrl() async {
    _setLoading(true);
    try {
      final response = await _paymentService.getStripeDashboardUrl();
      return response;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting Stripe dashboard URL: $e');
      }
      rethrow;
    } finally {
      _setLoading(false);
    }
  }
}
