import 'package:flutter/foundation.dart';
import 'package:pov/services/api/profile_service.dart';
import 'package:pov/models/spectator.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/hashtag.dart';
import 'package:pov/models/user_badge.dart';

class ProfileProvider with ChangeNotifier {
  final ProfileService _profileService;

  ProfileProvider(this._profileService) {
    _initializeData();
  }

  Spectator? _spectator;
  Creator? _creator;
  List<HashTag> _interests = [];
  List<UserBadge> _badges = [];
  bool _isLoading = false;
  bool _isInitialized = false;

  Spectator? get spectator => _spectator;
  Creator? get creator => _creator;
  List<HashTag> get interests => _interests;
  List<UserBadge> get badges => _badges;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<void> _initializeData() async {
    _setLoading(true);
    await Future.wait([
      loadSpectator(),
      loadInterests(),
      loadBadges(),
      loadCreatorAccount(),
    ]);
    _isInitialized = true;
    _setLoading(false);
  }

  Future<bool> loadSpectator() async {
    try {
      final result = await _profileService.getSpectator();
      if (result.containsKey('data')) {
        _spectator = Spectator.fromJson(result['data']);
        notifyListeners();
        return true;
      } else {
        print('Error loading spectator: ${result['message']}');
        return false;
      }
    } catch (e) {
      print('Exception while loading spectator: $e');
      return false;
    }
  }

  Future<void> updateProfilePicture(String picturePath) async {
    await _profileService.updateProfilePicture(picturePath);
    await loadSpectator();
  }

  Future<bool> loadInterests() async {
    try {
      _interests = await _profileService.getInterests();
      notifyListeners();
      return true;
    } catch (e) {
      print('Error loading interests: $e');
      return false;
    }
  }

  Future<bool> addRemoveInterest(Map<String, dynamic> interestsPayload) async {
    final result = await _profileService.addRemoveInterest(interestsPayload);
    if (result) {
      await loadInterests();
    }
    return result;
  }

  Future<List<HashTag>> searchInterests(String query) async {
    return await _profileService.searchInterests(query);
  }

  Future<List<HashTag>> getOrCreateInterests(List<String> interests) async {
    return await _profileService.getOrCreateInterests(interests);
  }

  Future<bool> createCreatorAccount(double subscriptionPrice) async {
    final result =
        await _profileService.createCreatorAccount(subscriptionPrice);
    if (result != null) {
      _creator = result;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> loadCreatorAccount() async {
    try {
      final result = await _profileService.getCreatorAccount();
      if (!result.containsKey('error')) {
        _creator = Creator.fromJson(result['data']);
        notifyListeners();
        return true;
      } else {
        print('Error loading creator account: ${result['message']}');
        return false;
      }
    } catch (e) {
      print('Error loading creator account: $e');
      return false;
    }
  }

  Future<List<Creator>> getPopularCreators() async {
    return await _profileService.getPopularCreators();
  }

  Future<bool> updateUserDetails(
      String username, String firstName, String lastName) async {
    final result =
        await _profileService.updateUserDetails(username, firstName, lastName);
    if (!result.containsKey('error')) {
      await loadSpectator();
      return true;
    }
    return false;
  }

  Future<Map<String, dynamic>> getCreatorLiveStatus(int creatorId) async {
    return await _profileService.getCreatorLiveStatus(creatorId);
  }

  Future<List<Creator>> searchCreators(String query, {String? interest}) async {
    return await _profileService.searchCreators(query, interest: interest);
  }

  Future<bool> loadBadges() async {
    try {
      _badges = await _profileService.getUserBadges();
      notifyListeners();
      return true;
    } catch (e) {
      print('Error loading badges: $e');
      return false;
    }
  }

  Future<List<UserBadge>> getAllBadges() async {
    return await _profileService.getAllBadges();
  }

  Future<bool> sendInvite(Creator creator, int visionId) async {
    try {
      final result = await _profileService.sendInvite(creator, visionId);
      if (!result.containsKey('error')) {
        notifyListeners();
        return true;
      } else {
        print('Error sending invite: ${result['message']}');
        return false;
      }
    } catch (e) {
      print('Error sending invite: $e');
      return false;
    }
  }
  Future<bool> cancelInvite(Creator creator) async {
    try {
      final result = await _profileService.cancelInvite(creator);
      if (!result.containsKey('error')) {
        notifyListeners();
        return true;
      } else {
        print('Error canceling invite: ${result['message']}');
        return false;
      }
    } catch (e) {
      print('Error canceling invite: $e');
      return false;
    }
  }

  // Method to manually trigger a refresh of all data
  Future<void> refreshAllData() async {
    _setLoading(true);
    await _initializeData();
    _setLoading(false);
  }
}
