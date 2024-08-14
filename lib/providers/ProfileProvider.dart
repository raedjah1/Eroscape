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

  Future<void> loadSpectator() async {
    final result = await _profileService.getSpectator();
    if (result.containsKey('data')) {
      _spectator = result['data'];
      notifyListeners();
    }
  }

  Future<void> updateProfilePicture(String picturePath) async {
    await _profileService.updateProfilePicture(picturePath);
    await loadSpectator();
  }

  Future<void> loadInterests() async {
    _interests = await _profileService.getInterests();
    notifyListeners();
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
    final result = await _profileService.createCreatorAccount(subscriptionPrice);
    if (result != null) {
      _creator = result;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> loadCreatorAccount() async {
    final result = await _profileService.getCreatorAccount();
    if (!result.containsKey('error') && result['data']) {
      _creator = Creator.fromJson(result['data']);
      notifyListeners();
    }
  }

  Future<List<Creator>> getPopularCreators() async {
    return await _profileService.getPopularCreators();
  }

  Future<bool> updateUserDetails(String username, String firstName, String lastName) async {
    final result = await _profileService.updateUserDetails(username, firstName, lastName);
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

  Future<void> loadBadges() async {
    _badges = await _profileService.getUserBadges();
    notifyListeners();
  }

  Future<List<UserBadge>> getAllBadges() async {
    return await _profileService.getAllBadges();
  }

  // Method to manually trigger a refresh of all data
  Future<void> refreshAllData() async {
    _setLoading(true);
    await _initializeData();
    _setLoading(false);
  }
}