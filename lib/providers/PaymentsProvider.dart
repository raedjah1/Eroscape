import 'package:flutter/foundation.dart';
import 'package:pov/models/payment_method.dart';
import 'package:pov/models/tip.dart';
import 'package:pov/services/api/payments_service.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

class PaymentsProvider with ChangeNotifier {
  final PaymentService _paymentService;

  List<UserPaymentMethod> _paymentMethods = [];
  bool _isLoading = false;
  double _availableBalance = 0.0;
  double _pendingBalance = 0.0;
  String _monetizationStatus = 'inactive';
  bool _canAcceptPayments = false;
  int _creditBalance = 0;
  String? _currentSubscriptionTier;
  CustomerInfo? _customerInfo;

  List<UserPaymentMethod> get paymentMethods => _paymentMethods;
  bool get isLoading => _isLoading;
  double get availableBalance => _availableBalance;
  double get pendingBalance => _pendingBalance;
  String get monetizationStatus => _monetizationStatus;
  bool get canAcceptPayments => _canAcceptPayments;
  int get creditBalance => _creditBalance;
  String? get currentSubscriptionTier => _currentSubscriptionTier;
  CustomerInfo? get customerInfo => _customerInfo;

  PaymentsProvider(this._paymentService) {
    initializePurchases();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<void> initializePurchases() async {
    await Purchases.setLogLevel(LogLevel.debug);
    await refreshPurchaserInfo();
  }

  Future<void> refreshPurchaserInfo() async {
    try {
      _customerInfo = await Purchases.getCustomerInfo();
      await fetchCreditBalance(); // Fetch latest balance from backend
      notifyListeners();
    } catch (e) {
      print('Error refreshing purchaser info: $e');
    }
  }

  Future<void> fetchCreditBalance() async {
    try {
      final balance = await _paymentService.getCreditBalance();
      print('Credit balance: $balance');
      _creditBalance = balance;
      notifyListeners();
    } catch (e) {
      print('Error fetching credit balance: $e');
    }
  }

  Future<void> refreshCreditBalance() async {
    await fetchCreditBalance();
  }

  Future<bool> purchasePackage(Package package) async {
    try {
      _setLoading(true);
      _customerInfo = await Purchases.purchasePackage(package);
      await fetchCreditBalance(); // Refresh balance after purchase
      return true;
    } catch (e) {
      print('Error purchasing package: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> restorePurchases() async {
    try {
      _setLoading(true);
      _customerInfo = await Purchases.restorePurchases();
      await fetchCreditBalance();
      return true;
    } catch (e) {
      print('Error restoring purchases: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<Tip> sendTip({
    required int amount,
    required int creatorId,
    String? commentText,
  }) async {
    _setLoading(true);
    try {
      final tip = await _paymentService.sendTip(
        amount: amount,
        creatorId: creatorId,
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
      _availableBalance = balanceData['available'] ?? 0.0;
      _pendingBalance = balanceData['pending'] ?? 0.0;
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

  Future<bool> cancelSubscription() async {
    try {
      _setLoading(true);
      // Note: This will only mark for cancellation at end of term
      await Purchases.beginRefundRequestForActiveEntitlement();
      await refreshPurchaserInfo();
      return true;
    } catch (e) {
      print('Error cancelling subscription: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }
}
