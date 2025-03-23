import 'dart:io';
import 'dart:convert';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:pov/models/user.dart';
import 'package:pov/services/api/profile_service.dart';
import 'package:pov/models/spectator.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/hashtag.dart';
import 'package:pov/models/user_badge.dart';
import 'package:pov/models/activity_item.dart';
import 'package:crypto/crypto.dart';
import 'package:pov/models/visions.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ip_country_lookup/ip_country_lookup.dart';

class ProfileProvider with ChangeNotifier {
  final ProfileService _profileService;

  // Add a stream controller for user mode changes
  final _modeChangeController = StreamController<bool>.broadcast();
  
  // Stream getter to listen for mode changes (true = creator mode, false = spectator mode)
  Stream<bool> get modeChangeStream => _modeChangeController.stream;

  ProfileProvider(this._profileService) {
    _initializeData();
  }

  Spectator? _spectator;
  Creator? _creator;
  List<HashTag> _interests = [];
  List<UserBadge> _badges = [];
  bool _isLoading = false;
  bool _isInitialized = false;
  List<ActivityItem> _activities = [];
  List<Map<String, dynamic>> _promotions = [];
  List<User> _blockedUsers = [];
  List<Vision> _watchHistory = [];

  int? _id;
  String? _username;
  String? _bio;
  String? _profilePicUrl;
  String? _coverPicUrl;
  bool? _isVerified;

  // Add notification settings state
  bool _notifySubscriptions = false;
  bool _notifyRecommendedVisions = true;
  bool _notifyCommentReplies = false;
  bool _notifyVisionActivity = false;
  
  // Flag to indicate if we've loaded cached creator data
  bool _hasLoadedCreatorCache = false;
  
  // Cached subscriber count value to prevent showing 0
  int? _cachedSubscriberCount;

  // Getters for notification settings
  bool get notifySubscriptions => _notifySubscriptions;
  bool get notifyRecommendedVisions => _notifyRecommendedVisions;
  bool get notifyCommentReplies => _notifyCommentReplies;
  bool get notifyVisionActivity => _notifyVisionActivity;

  int? get id => _id;
  String? get username => _username;
  String? get bio => _bio;
  String? get profilePicUrl => _profilePicUrl;
  String? get coverPicUrl => _coverPicUrl;
  bool? get isVerified => _isVerified;

  Spectator? get spectator => _spectator;
  
  // Modified getter to use cached values when appropriate
  Creator? get creator {
    if (_creator == null && !_hasLoadedCreatorCache) {
      // Load cached creator data if available
      _loadCachedCreatorData();
    }
    return _creator;
  }
  
  // Get subscriber count, falling back to cached value if needed
  int get subscriberCount {
    if (_creator != null) {
      // Use live data if available and cache it
      _cachedSubscriberCount = _creator!.subscribers;
      return _creator!.subscribers;
    } else if (_cachedSubscriberCount != null) {
      // Fall back to cached data
      return _cachedSubscriberCount!;
    }
    // Return 0 if we have no data at all
    return 0;
  }
  
  // Check if subscriber count is ready to display
  bool get hasSubscriberCount {
    // Consider data ready only if we have a non-zero count or explicitly loaded data
    final hasData = (_creator != null && _creator!.subscribers > 0) || 
                    (_cachedSubscriberCount != null && _cachedSubscriberCount! > 0) || 
                    (_hasLoadedCreatorCache && !_isLoading);
    
    // If we don't have data yet, try loading from cache
    if (!hasData && !_hasLoadedCreatorCache) {
      _loadCachedCreatorData();
    }
    
    return hasData;
  }
  
  List<HashTag> get interests => _interests;
  List<UserBadge> get badges => _badges;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  List<ActivityItem> get activities => _activities;
  List<Map<String, dynamic>> get promotions => _promotions;
  List<User> get blockedUsers => _blockedUsers;
  List<Vision> get watchHistory => _watchHistory;
  bool get isCreatorMode => _creator != null;

  // Helper methods
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // Cache the current creator data
  Future<void> _cacheCreatorData() async {
    if (_creator == null) return;
    
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Cache subscriber count for immediate access
      await prefs.setInt('cached_subscriber_count', _creator!.subscribers);
      
      // Cache full creator data
      final creatorJson = _creator!.toJson();
      await prefs.setString('cached_creator_data', json.encode(creatorJson));
      debugPrint('Cached creator data with ${_creator!.subscribers} subscribers');
    } catch (e) {
      debugPrint('Error caching creator data: $e');
    }
  }
  
  // Load cached creator data
  Future<void> _loadCachedCreatorData() async {
    if (_hasLoadedCreatorCache) return;
    
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Load cached subscriber count
      _cachedSubscriberCount = prefs.getInt('cached_subscriber_count');
      
      // Load full creator data if available
      final cachedCreatorJson = prefs.getString('cached_creator_data');
      if (cachedCreatorJson != null && _creator == null) {
        try {
          final creatorMap = json.decode(cachedCreatorJson);
          _creator = Creator.fromJson(creatorMap);
          debugPrint('Loaded creator from cache with ${_creator!.subscribers} subscribers');
          notifyListeners();
        } catch (e) {
          debugPrint('Error parsing cached creator data: $e');
        }
      } else if (_cachedSubscriberCount != null) {
        debugPrint('Using cached subscriber count: $_cachedSubscriberCount');
      }
      
      _hasLoadedCreatorCache = true;
    } catch (e) {
      debugPrint('Error loading cached creator data: $e');
      _hasLoadedCreatorCache = true;
    }
  }

  Future<void> _initializeData() async {
    if (_isInitialized) return;
    
    // First load any cached data
    await _loadCachedCreatorData();
    
    _setLoading(true);

    try {
      final userProfileData = await _profileService.getUserProfile();
      
      if (!userProfileData.containsKey('error')) {
        debugPrint('User profile data: $userProfileData');
        _id = userProfileData['id'];
        _username = userProfileData['username'];
        _bio = userProfileData['bio'];
        _profilePicUrl = userProfileData['profile_picture_url'];
        _coverPicUrl = userProfileData['cover_picture_url'];
        _isVerified = userProfileData['is_verified'];

        await _updateSharedPreferences();

        final prefs = await SharedPreferences.getInstance();
        final userMode = prefs.getString('user_mode');

        if (userProfileData['is_creator'] || userMode == 'creator') {
          await loadCreator();
        } else {
          await loadSpectator();
        }

        await Future.wait([
          loadInterests(),
          loadBadges(),
          _loadBlockedUsers(),
          _updateUserCountry(),
          _loadNotificationSettings(),
        ]);

        notifyListeners();
      } else {
        debugPrint('Error loading user profile: ${userProfileData['message']}');
      }
    } catch (e) {
      debugPrint('Error during initialization: $e');
    } finally {
      _isInitialized = true;
      _setLoading(false);
    }
  }

  Future<bool> refreshAllData() async {
    // Try to load from cache first before making any network requests
    await _loadCachedCreatorData();
    
    _setLoading(true);
    try {
      // First load the user profile data
      final userProfileData = await _profileService.getUserProfile();
      
      if (!userProfileData.containsKey('error')) {
        // Store the user profile data
        _username = userProfileData['username'];
        _bio = userProfileData['bio'];
        _profilePicUrl = userProfileData['profile_picture_url'];
        _coverPicUrl = userProfileData['cover_picture_url'];
        _isVerified = userProfileData['is_verified'];

        // Update SharedPreferences
        await _updateSharedPreferences();

        // Get the user mode from SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        final userMode = prefs.getString('user_mode');

        // Update the provider state based on user profile or stored mode
        if (userProfileData['is_creator'] || userMode == 'creator') {
          await loadCreator();
        } else {
          await loadSpectator();
        }

        // Load supporting data
        await Future.wait([
          loadInterests(),
          loadBadges(),
          _loadBlockedUsers(),
        ]);

        // Cache updated data
        _cacheCreatorData();

        notifyListeners();
        
        return true;
      } else {
        debugPrint('Error loading user profile: ${userProfileData['message']}');
        return false;
      }
    } catch (e) {
      debugPrint('Error during refresh: $e');
      return false;
    } finally {
      _isLoading = false;
      _isInitialized = true;
      notifyListeners();
    }
  }

  Future<void> _updateSharedPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      await prefs.setInt('user_id', _id ?? 0);
      await prefs.setString('username', _username ?? '');
      await prefs.setString('profile_picture_url', _profilePicUrl ?? '');
      await prefs.setString('cover_picture_url', _coverPicUrl ?? '');
      await prefs.setString('bio', _bio ?? '');
      await prefs.setBool('is_verified', _isVerified ?? false);
      
      // Save creator/spectator specific data
      if (_creator != null) {
        await prefs.setString('user_mode', 'creator');
      } else if (_spectator != null) {
        await prefs.setString('user_mode', 'spectator');
      }
    } catch (e) {
      print('Error updating SharedPreferences: $e');
    }
  }

  Future<void> _updateUserCountry() async {
    try {
      final lookup = IpCountryLookup();
      final countryInfo = await lookup.getIpLocationData();
      
      if (countryInfo.country_code != 'NA' && countryInfo.country_name != 'NA') {
        await _profileService.updateUserCountry(
          countryInfo.country_code,
          countryInfo.country_name,
        );
      }
    } catch (e) {
      print('Error updating user country: $e');
    }
  }

  Future<bool> loadSpectator() async {
    try {
      final result = await _profileService.getSpectator();
      
      // Enhanced error handling for the spectator data
      if (result.containsKey('data') && result['data'] != null) {
        final data = result['data'];
        if (data is Map<String, dynamic>) {
          _spectator = Spectator.fromJson(data);
          notifyListeners();
          return true;
        } else if (data is Spectator) {
          // Data is already a Spectator object
          _spectator = data;
          notifyListeners();
          return true;
        }
      } else if (result.containsKey('error')) {
        // Ensure the error is logged
        print('Error loading spectator: ${result['message']}');
        return false;
      }
      
      // If we reach here, we have an invalid response format
      print('Error loading spectator: Invalid response format');
      return false;
    } catch (e) {
      print('Exception while loading spectator: $e');
      
      // Even though we failed to load the spectator data,
      // we still want to ensure the UI is in spectator mode
      // since that's what the user requested
      _creator = null;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_mode', 'spectator');
      notifyListeners();
      
      // We return true here to avoid blocking UI navigation
      // The user can still use spectator mode features
      return true;
    }
  }

  Future<void> updateProfilePicture(String picturePath) async {
    await _profileService.updateProfilePicture(picturePath);
    await loadSpectator();
  }

  Future<bool> loadInterests() async {
    try {
      _interests = await _profileService.getUserInterests();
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

  Future<bool> loadCreator() async {
    try {
      final result = await _profileService.getCreatorAccount();
      if (result.containsKey('data')) {
        final data = result['data'];
        if (data is Map<String, dynamic>) {
          _creator = Creator.fromJson(data);
          
          // Cache updated creator data
          _cacheCreatorData();
          
          notifyListeners();
          return true;
        }
      }
      print('Error loading creator: Invalid response format');
      return false;
    } catch (e) {
      print('Exception while loading creator: $e');
      return false;
    }
  }

  Future<List<Creator>> getPopularCreators() async {
    final response = await _profileService.getPopularCreators();
    return response['results'] as List<Creator>;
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
        print('Error sending collab invite: ${result['message']}');
        return false;
      }
    } catch (e) {
      print('Error sending collab invite: $e');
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

  Future<Map<String, dynamic>> getAnalyticsOverview({int timeSpan = 30}) async {
    try {
      final result =
          await _profileService.getAnalyticsOverview(timeSpan: timeSpan);
      return result;
    } catch (e) {
      print('Error getting analytics overview: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> getAnalyticsDetailed({int timeSpan = 30}) async {
    try {
      final result =
          await _profileService.getAnalyticsDetailed(timeSpan: timeSpan);
      return result;
    } catch (e) {
      print('Error getting detailed analytics: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> getAnalyticsAudience({int timeSpan = 30}) async {
    try {
      final result =
          await _profileService.getAnalyticsAudience(timeSpan: timeSpan);
      return result;
    } catch (e) {
      print('Error getting audience analytics: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<List<Map<String, dynamic>>> getCollabInvites() async {
    try {
      final invites = await _profileService.getCollabInvites();
      notifyListeners();
      return invites;
    } catch (e) {
      print('Error getting collab invites: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getActivePromotions() async {
    try {
      final promotions = await _profileService.getActivePromotions();
      notifyListeners();
      _promotions = promotions;
      return promotions;
    } catch (e) {
      print('Error getting active promotions: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> acceptCollabInvite(int inviteId) async {
    try {
      final result = await _profileService.acceptCollabInvite(inviteId);
      notifyListeners();
      return result;
    } catch (e) {
      print('Error accepting collab invite: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> declineCollabInvite(int inviteId) async {
    try {
      final result = await _profileService.declineCollabInvite(inviteId);
      notifyListeners();
      return result;
    } catch (e) {
      print('Error declining collab invite: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> cancelPromotion(int promotionId) async {
    try {
      final result = await _profileService.cancelPromotion(promotionId);
      notifyListeners();
      return result;
    } catch (e) {
      print('Error canceling promotion: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> addPromotion(
      Map<String, dynamic> promotionData) async {
    try {
      final result = await _profileService.addPromotion(promotionData);
      if (result['error'] == null) {
        // If successful, refresh the active promotions
        await getActivePromotions();
      }
      notifyListeners();
      return result;
    } catch (e) {
      print('Error adding promotion: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<bool> removeActivity(int activityId) async {
    try {
      final result = await _profileService.removeActivity(activityId);
      if (!result.containsKey('error')) {
        await loadActivities();
        return true;
      } else {
        print('Error removing activity: ${result['message']}');
        return false;
      }
    } catch (e) {
      print('Error removing activity: $e');
      return false;
    }
  }

  Future<void> refreshUserProfile() async {
    if(_profilePicUrl != null) {
      return;
    }

    final userProfileData = await _profileService.getUserProfile();
    if (!userProfileData.containsKey('error')) {
      _username = userProfileData['username'];
      _bio = userProfileData['bio'];
      _profilePicUrl = userProfileData['profile_picture_url'];
      _coverPicUrl = userProfileData['cover_picture_url'];
      _isVerified = userProfileData['is_verified'];
    }
  }

  Future<void> loadActivities() async {
    try {
      _activities = await _profileService.getActivities();
      _activities.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      notifyListeners();
    } catch (e) {
      print('Error loading activities: $e');
    }
  }

  Future<Map<String, dynamic>> verifyVRCode(String code) async {
    try {
      final result = await _profileService.verifyVRCode(code);
      return {
        'valid': result['valid'] ?? false,
        'message': result['message'],
        'status': result['status'],
      };
    } catch (error) {
      print('Error verifying VR code: $error');
      return {
        'valid': false,
        'message': 'An unexpected error occurred',
        'status': 500,
      };
    }
  }

  Future<void> _loadBlockedUsers() async {
    try {
      _blockedUsers = await _profileService.getBlockedUsers();
      notifyListeners();
    } catch (e) {
      print('Error loading blocked users: $e');
    }
  }

  Future<bool> blockUser(int userId) async {
    try {
      final success = await _profileService.blockUser(userId);
      if (success) {
        await _loadBlockedUsers();
      }
      return success;
    } catch (e) {
      print('Error blocking user: $e');
      return false;
    }
  }

  Future<bool> unblockUser(int userId) async {
    try {
      final success = await _profileService.unblockUser(userId);
      if (success) {
        _blockedUsers.removeWhere((user) => user.pk == userId);
        notifyListeners();
      }
      return success;
    } catch (e) {
      print('Error unblocking user: $e');
      return false;
    }
  }

  Future<bool> checkUsernameAvailability(String username) async {
    try {
      return await _profileService.checkUsernameAvailability(username);
    } catch (e) {
      print('Error checking username availability: $e');
      return false;
    }
  }

  Future<bool> updateUserDetails(String username, String bio,
      File? profilePicture, File? profileBanner) async {
    try {
      final result = await _profileService.updateUserDetails(
          username, bio, profilePicture, profileBanner);
      if (result is Map && !result.containsKey('error')) {
        // Update local state
        _username = username;
        _bio = bio;
        if (result['profile_picture_url'] != null) {
          _profilePicUrl = result['profile_picture_url'];
        }
        if (result['cover_picture_url'] != null) {
          _coverPicUrl = result['cover_picture_url'];
        }

        // Update SharedPreferences
        await _updateSharedPreferences();

        // Update creator or spectator data based on current mode
        final prefs = await SharedPreferences.getInstance();
        final userMode = prefs.getString('user_mode');
        
        if (userMode == 'creator' || isCreatorMode) {
          await loadCreator();
        } else {
          await loadSpectator();
        }
        
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      print('Error updating user details: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>> changePassword(
      String currentPassword, String newPassword) async {
    try {
      // Hash the passwords before sending them to the backend
      String hashedCurrentPassword =
          sha256.convert(utf8.encode(currentPassword)).toString();
      String hashedNewPassword =
          sha256.convert(utf8.encode(newPassword)).toString();

      final result = await _profileService.changePassword(
          hashedCurrentPassword, hashedNewPassword);
      if (result['success']) {
        notifyListeners();
      }
      return result;
    } catch (e) {
      print('Error changing password: $e');
      return {'success': false, 'message': 'An unexpected error occurred'};
    }
  }

  Future<Map<String, dynamic>> initiateTwoFactorAuth(String phoneNumber) async {
    try {
      final result = await _profileService.initiateTwoFactorAuth(phoneNumber);
      notifyListeners();
      return result;
    } catch (e) {
      print('Error initiating two-factor authentication: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> verifyTwoFactorAuth(String code) async {
    try {
      final result = await _profileService.verifyTwoFactorAuth(code);
      if (result['success']) {
        // Update the user's two-factor auth status if successful
        await loadSpectator();
      }
      notifyListeners();
      return result;
    } catch (e) {
      print('Error verifying two-factor authentication: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> disableTwoFactorAuth() async {
    try {
      final result = await _profileService.disableTwoFactorAuth();
      if (result['success']) {
        // Update the user's two-factor auth status if successful
        await loadSpectator();
      }
      notifyListeners();
      return result;
    } catch (e) {
      print('Error disabling two-factor authentication: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<void> loadWatchHistory() async {
    try {
      _setLoading(true);
      final result = await _profileService.getWatchHistory();
      _watchHistory = result;
      notifyListeners();
    } catch (e) {
      print('Error loading watch history: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> removeFromWatchHistory(int visionId) async {
    try {
      final success = await _profileService.removeFromWatchHistory(visionId);
      if (success) {
        _watchHistory.removeWhere((vision) => vision.pk == visionId);
        notifyListeners();
      }
      return success;
    } catch (e) {
      print('Error removing from watch history: $e');
      return false;
    }
  }

  Future<bool> clearWatchHistory() async {
    try {
      final success = await _profileService.clearWatchHistory();
      if (success) {
        _watchHistory.clear();
        notifyListeners();
      }
      return success;
    } catch (e) {
      print('Error clearing watch history: $e');
      return false;
    }
  }

  Future<bool> addToWatchHistory(int visionId) async {
    try {
      final success = await _profileService.addToWatchHistory(visionId);
      if (success) {
        await loadWatchHistory();
      }
      return success;
    } catch (e) {
      print('Error adding to watch history: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>> sendSupportRequest(
      String issueType, String additionalInfo) async {
    try {
      final result =
          await _profileService.sendSupportRequest(issueType, additionalInfo);
      return result;
    } catch (e) {
      print('Error sending support request: $e');
      return {'success': false, 'message': 'An unexpected error occurred'};
    }
  }

  Future<void> clearUserData() async {
    _spectator = null;
    _creator = null;
    _interests.clear();
    _badges.clear();
    _activities.clear();
    _promotions.clear();
    _blockedUsers.clear();
    _watchHistory.clear();
    _username = null;
    _bio = null;
    _profilePicUrl = null;
    _coverPicUrl = null;
    _isVerified = null;
    _isInitialized = false;

    // Clear SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('username');
    await prefs.remove('profile_picture_url');
    await prefs.remove('cover_picture_url');
    await prefs.remove('bio');
    await prefs.remove('is_verified');
    await prefs.remove('user_mode');
    await prefs.remove('auth_token');
    await prefs.remove('profile_setup_completed');
    await prefs.remove('last_profile_update_time');

    notifyListeners();
  }

  Future<List<HashTag>> getPopularInterests() async {
    try {
      final result = await _profileService.getInterests();
      return result;
    } catch (e) {
      print('Error fetching interests: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> sendPasswordResetLink(String email) async {
    try {
      final result = await _profileService.sendPasswordResetLink(email);
      return result;
    } catch (e) {
      print('Error sending password reset link: $e');
      return {
        'success': false,
        'message': 'Failed to send password reset link'
      };
    }
  }

  Future<Map<String, dynamic>> initiateEmailVerification(String email, {bool isForgotPassword = false}) async {
    try {
      final result = await _profileService.initiateEmailVerification(
        email,
        isForgotPassword: isForgotPassword,
      );
      return result;
    } catch (e) {
      print('Error initiating email verification: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> verifyEmail({
    required String code,
    required String email,
    required String requestId,
  }) async {
    try {
      final result = await _profileService.verifyEmail(
        code: code,
        email: email,
        requestId: requestId,
      );
      if (result['success']) {
        // Update user profile after successful verification
        await refreshAllData();
      }
      return result;
    } catch (e) {
      print('Error verifying email: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> resendEmailVerificationCode(String email) async {
    try {
      final result = await _profileService.resendEmailVerificationCode(email);
      return result;
    } catch (e) {
      print('Error resending verification code: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String newPassword,
  }) async {
    try {
      final result = await _profileService.resetPassword(
        email: email,
        newPassword: newPassword,
      );
      return result;
    } catch (e) {
      print('Error resetting password: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<void> _loadNotificationSettings() async {
    try {
      final result = await _profileService.getNotificationSettings();
      if (!result.containsKey('error') && result['settings'] != null) {
        final settings = result['settings'];
        _notifySubscriptions = settings['notify_subscriptions'] ?? false;
        _notifyRecommendedVisions = settings['notify_recommended_visions'] ?? true;
        _notifyCommentReplies = settings['notify_comment_replies'] ?? false;
        _notifyVisionActivity = settings['notify_vision_activity'] ?? false;
        notifyListeners();
      }
    } catch (e) {
      print('Error loading notification settings: $e');
    }
  }

  Future<bool> updateNotificationSetting(String setting, bool value) async {
    // Store the previous value
    bool previousValue;
    switch (setting) {
      case 'notify_subscriptions':
        previousValue = _notifySubscriptions;
        _notifySubscriptions = value;
        break;
      case 'notify_recommended_visions':
        previousValue = _notifyRecommendedVisions;
        _notifyRecommendedVisions = value;
        break;
      case 'notify_comment_replies':
        previousValue = _notifyCommentReplies;
        _notifyCommentReplies = value;
        break;
      case 'notify_vision_activity':
        previousValue = _notifyVisionActivity;
        _notifyVisionActivity = value;
        break;
      default:
        return false;
    }

    // Notify listeners immediately for responsive UI
    notifyListeners();

    try {
      final result = await _profileService.updateNotificationSettings({
        setting: value,
      });

      if (result.containsKey('error')) {
        // If there was an error, revert the change
        switch (setting) {
          case 'notify_subscriptions':
            _notifySubscriptions = previousValue;
            break;
          case 'notify_recommended_visions':
            _notifyRecommendedVisions = previousValue;
            break;
          case 'notify_comment_replies':
            _notifyCommentReplies = previousValue;
            break;
          case 'notify_vision_activity':
            _notifyVisionActivity = previousValue;
            break;
        }
        notifyListeners();
        return false;
      }
      return true;
    } catch (e) {
      // If there was an error, revert the change
      switch (setting) {
        case 'notify_subscriptions':
          _notifySubscriptions = previousValue;
          break;
        case 'notify_recommended_visions':
          _notifyRecommendedVisions = previousValue;
          break;
        case 'notify_comment_replies':
          _notifyCommentReplies = previousValue;
          break;
        case 'notify_vision_activity':
          _notifyVisionActivity = previousValue;
          break;
      }
      notifyListeners();
      return false;
    }
  }

  Future<Map<String, dynamic>> toggleCreatorReminder(int creatorId) async {
    try {
      final result = await _profileService.toggleCreatorReminder(creatorId);
      return result;
    } catch (e) {
      print('Error toggling creator reminder: $e');
      return {'error': true, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> reportContent({
    required String type,
    required int reportedUserId,
    String? reason,
    int? visionId,
    String? chatMessage,
    int? commentId,
  }) async {
    try {
      final result = await _profileService.reportContent(
        type: type,
        reportedUserId: reportedUserId,
        reason: reason,
        visionId: visionId,
        chatMessage: chatMessage,
        commentId: commentId,
      );
      return result;
    } catch (e) {
      print('Error submitting report: $e');
      return {
        'success': false,
        'message': 'An unexpected error occurred while submitting the report',
      };
    }
  }

  void updateCreatorLocally(Creator updatedCreator) {
    _creator = updatedCreator;
    notifyListeners();
  }

  Future<bool> toggleCreatorMode() async {
    try {
      if (isCreatorMode) {
        // Switch to spectator mode
        _creator = null;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_mode', 'spectator');
        await loadSpectator(); // Ensure spectator data is loaded
        notifyListeners();
        
        // Notify listeners via the stream that mode has changed to spectator
        _modeChangeController.add(false);
        
        return true; // Spectator mode toggle always succeeds
      } else {
        // Attempt to switch to creator mode
        final success = await loadCreatorAccount();
        
        if (success) {
          // Notify listeners via the stream that mode has changed to creator
          _modeChangeController.add(true);
        }
        
        return success; // Return whether creator mode loading succeeded
      }
    } catch (e) {
      print('Error toggling creator mode: $e');
      return false; // Return false on any error
    }
  }

  Future<bool> loadCreatorAccount() async {
    try {
      // First check if profile setup is completed
      final prefs = await SharedPreferences.getInstance();
      final profileSetupCompleted = prefs.getBool('profile_setup_completed') ?? false;
      
      final result = await _profileService.getCreatorAccount();
      if (!result.containsKey('error')) {
        _creator = Creator.fromJson(result['data']);
        // Save the creator mode to SharedPreferences
        await prefs.setString('user_mode', 'creator');
        
        // Cache the updated creator data
        _cacheCreatorData();
        
        notifyListeners();
        return true;
      } else {
        // If we have an error but the profile is already set up,
        // we should still return true to avoid showing the setup screen again
        if (profileSetupCompleted && _username != null && !_username!.contains('@')) {
          // Try to create a new creator account with default settings
          try {
            print('Attempting to create creator account for existing user');
            final defaultSubscriptionPrice = 5.99; // Default subscription price
            final creatorResult = await createCreatorAccount(defaultSubscriptionPrice);
            
            if (creatorResult) {
              // Successfully created a creator account
              await prefs.setString('user_mode', 'creator');
              print('Successfully created creator account on mode switch');
              notifyListeners();
              return true;
            }
          } catch (e) {
            print('Error creating creator account on mode switch: $e');
          }
          
          // Even if creator account creation failed, still allow mode switch
          // for users who have completed profile setup
          await prefs.setString('user_mode', 'creator');
          notifyListeners();
          print('Profile is already set up, switching to creator mode despite error: ${result['message']}');
          return true;
        }
        
        print('Error loading creator account: ${result['message']}');
        return false;
      }
    } catch (e) {
      print('Error loading creator account: $e');
      return false;
    }
  }

  Future<bool> toggleUserMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String currentMode = prefs.getString('user_mode') ?? 'spectator';
      
      if (currentMode == 'spectator') {
        // Switch to creator mode
        _creator = null; // Reset to ensure fresh data load
        await prefs.setString('user_mode', 'creator');
        final success = await loadCreator();
        
        if (success) {
          _spectator = null; // Clear spectator data
          notifyListeners();
          
          // Notify listeners via the stream that mode has changed to creator
          _modeChangeController.add(true);
          
          return true;
        } else {
          // If creator load fails, revert back
          await prefs.setString('user_mode', 'spectator');
          return false;
        }
      } else {
        // Switch to spectator mode
        _spectator = null; // Reset to ensure fresh data load
        await prefs.setString('user_mode', 'spectator');
        
        try {
          final success = await loadSpectator();
          
          if (success) {
            _creator = null; // Clear creator data
            notifyListeners();
            
            // Notify listeners via the stream that mode has changed to spectator
            _modeChangeController.add(false);
            
            return true;
          } else {
            // Even if loading spectator data fails, we still want to allow
            // the user to switch to spectator mode as it's less restrictive
            _creator = null; // Ensure creator mode is cleared
            notifyListeners();
            
            // Notify listeners via the stream that mode has changed to spectator
            _modeChangeController.add(false);
            
            // Show in logs that there was an issue, but allow navigation
            print('Warning: Failed to load spectator data, but continuing with mode switch');
            return true;
          }
        } catch (e) {
          print('Error during spectator mode switch: $e');
          
          // Even on error, still allow switching to spectator mode
          _creator = null;
          notifyListeners();
          _modeChangeController.add(false);
          
          return true;
        }
      }
    } catch (e) {
      print('Error toggling user mode: $e');
      return false;
    }
  }

  @override
  void dispose() {
    // Close the stream controller when the provider is disposed
    _modeChangeController.close();
    super.dispose();
  }
}
