import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/widgets/hashtag/HashtagButton.dart';
import '../../models/hashtag.dart';
import '../../services/api/api_integration_service.dart';
import '../../services/api/profile_service.dart';
import '../../utils/input_sanitizer.dart';
import '../../utils/app_strings.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pov/screens/spectator_screens/home_screen.dart';
import 'package:pov/screens/creator/main_screen.dart';
import 'package:pov/services/navigation_service.dart';

class ChooseInterestsScreen extends StatefulWidget {
  final bool isFirstTimeSetup;
  
  const ChooseInterestsScreen({
    super.key,
    this.isFirstTimeSetup = false
  });

  @override
  _ChooseInterestsScreenState createState() => _ChooseInterestsScreenState();
}

class _ChooseInterestsScreenState extends State<ChooseInterestsScreen> {
  final TextEditingController _hashtagController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final List<String> _selectedHashtags = [];
  final List<String> _initialHashtags = [];
  List<HashTag> _trendingHashtags = [];
  List<HashTag> _searchResults = [];
  Timer? _debounce;
  bool _showError = false;
  bool _errorMessageVisible = false;
  String _errorMessage = '';
  bool _isProcessing = false;
  bool _isSearching = false;
  bool _isTrendingLoading = true;
  String? _trendingError;
  late ProfileService _profileService;
  late KeyboardVisibilityController _keyboardVisibilityController;
  bool _isKeyboardVisible = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
    _profileService = ProfileService(
        Provider.of<APIIntegrationService>(context, listen: false));
    _loadUserInterests();
    fetchTrendingHashtags();
    
    _keyboardVisibilityController = KeyboardVisibilityController();
    _keyboardVisibilityController.onChange.listen((bool visible) {
      if (mounted) {
        setState(() {
          _isKeyboardVisible = visible;
        });
      }
    });
  }

  Future<void> _loadUserInterests() async {
    try {
      final interests = await _profileService.getUserInterests();
      setState(() {
        _initialHashtags.addAll(interests.map((i) => i.name));
        _selectedHashtags.addAll(_initialHashtags);
      });
    } catch (error) {
      print("Failed to load user interests: $error");
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    _hashtagController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _handleFocusChange() {
    setState(() {});
  }

  Future<void> fetchTrendingHashtags() async {
    setState(() {
      _isTrendingLoading = true;
      _trendingError = null;
    });

    try {
      List<HashTag> fetchedInterests =
          await Provider.of<ProfileProvider>(context, listen: false)
              .getPopularInterests();
      if (mounted) {
        setState(() {
          _trendingHashtags = fetchedInterests.take(8).toList();
          _isTrendingLoading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _trendingError =
              "Failed to load trending hashtags. Please try again.";
          _isTrendingLoading = false;
        });
      }
    }
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    setState(() {
      _isSearching = query.isNotEmpty;
    });
    _debounce = Timer(const Duration(milliseconds: 300), () {
      searchInterests(query);
    });
  }

  Future<void> searchInterests(String query) async {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }
    try {
      List<HashTag> searchedInterests =
          await Provider.of<ProfileProvider>(context, listen: false)
              .searchInterests(query);
      setState(() {
        _searchResults = searchedInterests;
        _isSearching = false;
      });
    } catch (error) {
      print("Failed to search interests: $error");
      setState(() {
        _isSearching = false;
      });
    }
  }

  Future<void> updateInterests() async {
    // Check if we need minimum interests for first time setup
    if (widget.isFirstTimeSetup && _selectedHashtags.length < 4) {
      setState(() {
        _showError = true;
        _errorMessageVisible = true;
        _errorMessage = 'Please select at least 4 interests to continue';
      });
      
      // Hide error message after 3 seconds
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) {
          setState(() {
            _errorMessageVisible = false;
          });
        }
      });
      
      return;
    }

    try {
      setState(() {
        _showError = false;
        _isProcessing = true;
      });

      List<String> addedInterests = _selectedHashtags
          .where((tag) => !_initialHashtags.contains(tag))
          .toList();
      List<String> removedInterests = _initialHashtags
          .where((tag) => !_selectedHashtags.contains(tag))
          .toList();

      Map<String, dynamic> payload = {
        'add_interests': addedInterests,
        'remove_interests': removedInterests
      };

      bool success = await Provider.of<ProfileProvider>(context, listen: false)
          .addRemoveInterest(payload);

      if (success) {
        if (mounted) {
          // For first time setup, mark profile setup as completed and navigate to home screen
          if (widget.isFirstTimeSetup) {
            // Mark profile setup as completed
            await NavigationService.saveProfileCompletionStatus(true);
            
            // Get user mode
            final prefs = await SharedPreferences.getInstance();
            final userMode = prefs.getString('user_mode') ?? 'spectator';
            
            // *** NEW CODE: Ensure both spectator and creator accounts are set up ***
            final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
            
            try {
              // First, ensure we have a spectator account
              final hasSpectator = await profileProvider.loadSpectator();
              
              // Then, try to create/load a creator account with a default subscription price
              // Even if this fails, we'll still continue with the flow
              try {
                if (userMode != 'creator') {
                  // We're in spectator mode but ensuring creator account exists
                  await profileProvider.createCreatorAccount(5.99); // Default price
                } else {
                  // We're already in creator mode, make sure it's loaded
                  await profileProvider.loadCreator();
                }
              } catch (e) {
                print('Non-critical error setting up creator account during first-time setup: $e');
                // Don't let this error interrupt the flow - we'll try again when user switches modes
              }
              
              // Then switch back to the user's selected mode
              // (This ensures proper UI state regardless of what account setup succeeded)
              if (userMode == 'creator') {
                await profileProvider.loadCreator();
              } else {
                await profileProvider.loadSpectator();
              }
            } catch (e) {
              print('Error ensuring both account types exist: $e');
              // Continue with flow even if there was an error
            }
            
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Profile setup completed successfully')),
            );
            
            // Navigate to appropriate screen based on user mode
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => userMode == 'creator' 
                  ? const CreatorMainScreen() 
                  : HomeScreen(),
              ),
            );
          } else {
            // Regular update, just go back
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Interests updated successfully')),
            );
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to update interests. Please try again.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${error.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  void _toggleHashtag(String hashtag) {
    setState(() {
      if (_selectedHashtags.contains(hashtag)) {
        _selectedHashtags.remove(hashtag);
      } else {
        _selectedHashtags.add(hashtag);
      }
      _showError = false;
    });
  }

  void _addHashtag(String hashtag) {
    setState(() {
      if (!_selectedHashtags.contains(hashtag)) {
        _selectedHashtags.add(hashtag);
      }
      if (_trendingHashtags.every((element) => element.name != hashtag)) {
        _trendingHashtags.add(HashTag(name: hashtag));
      }
      _showError = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: () {
        if (_isKeyboardVisible) {
          FocusScope.of(context).unfocus();
        }
      },
      child: Scaffold(
        backgroundColor: theme.colorScheme.surface,
        appBar: AppBar(
          title: Text(widget.isFirstTimeSetup ? 'Set Your Interests' : 'Update Interests'),
          backgroundColor: theme.colorScheme.surface,
          automaticallyImplyLeading: !widget.isFirstTimeSetup, // Hide back button for first time setup
          leading: widget.isFirstTimeSetup ? null : IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 20),
                  Text(
                    widget.isFirstTimeSetup ? 'Select Your Interests' : 'Your Interests',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.isFirstTimeSetup 
                      ? 'Select at least 4 interests to personalize your experience'
                      : 'Select or unselect hashtags to update your interests',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                  if (_showError && _errorMessageVisible) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.withOpacity(0.5))
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: Colors.red, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage,
                              style: const TextStyle(
                                color: Colors.red,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  TextField(
                    controller: _hashtagController,
                    focusNode: _focusNode,
                    onChanged: _onSearchChanged,
                    style: TextStyle(
                      color: theme.colorScheme.onSurface,
                      fontFamily: 'GilroyRegular',
                      height: 1.3,
                      fontSize: 14.sp,
                      fontFamilyFallback: [
                        'Apple Color Emoji', 
                        'Segoe UI Emoji', 
                        'Noto Color Emoji', 
                        'Android Emoji', 
                        'EmojiSymbols'
                      ],
                    ),
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (value) {
                      FocusScope.of(context).unfocus();
                      if (value.trim().isNotEmpty) {
                        searchInterests(value);
                      }
                    },
                    decoration: InputDecoration(
                      hintText: 'Search Hashtags',
                      hintStyle: TextStyle(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                        fontFamily: 'GilroyRegular',
                        fontSize: 14.sp,
                        fontFamilyFallback: [
                          'Apple Color Emoji', 
                          'Segoe UI Emoji', 
                          'Noto Color Emoji', 
                          'Android Emoji', 
                          'EmojiSymbols'
                        ],
                      ),
                      filled: true,
                      fillColor: theme.colorScheme.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 12.h,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        color: _focusNode.hasFocus
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurface,
                        size: 20.sp,
                      ),
                      suffixIcon: _isSearching
                          ? Padding(
                              padding: EdgeInsets.all(12.0.w),
                              child: SizedBox(
                                height: 20.h,
                                width: 20.w,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            )
                          : _hashtagController.text.isNotEmpty
                              ? IconButton(
                                  icon: Icon(
                                    Icons.clear,
                                    color: theme.colorScheme.onSurface,
                                    size: 20.sp,
                                  ),
                                  onPressed: () {
                                    _hashtagController.clear();
                                    setState(() {
                                      _searchResults = [];
                                      _isSearching = false;
                                    });
                                    if (_isKeyboardVisible) {
                                      FocusScope.of(context).unfocus();
                                    }
                                  },
                                )
                              : null,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_searchResults.isNotEmpty)
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: _searchResults.map((interest) {
                        final isSelected =
                            _selectedHashtags.contains(interest.name);
                        return HashtagButton(
                          hashtag: interest.name,
                          onPressed: () => _addHashtag(interest.name),
                          color: isSelected
                              ? theme.colorScheme.primary
                              : theme.colorScheme.surface,
                        );
                      }).toList(),
                    ),
                  const SizedBox(height: 20),
                  if (_isTrendingLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20.0),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (_trendingError != null)
                    Center(
                      child: Column(
                        children: [
                          Text(
                            _trendingError!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.red,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 10),
                          ElevatedButton(
                            onPressed: fetchTrendingHashtags,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Popular Hashtags',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Center(
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 10,
                            runSpacing: 10,
                            children: _trendingHashtags.map((interest) {
                              final isSelected =
                                  _selectedHashtags.contains(interest.name);
                              return HashtagButton(
                                hashtag: interest.name,
                                onPressed: () => _toggleHashtag(interest.name),
                                color: isSelected
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.surface,
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 40),
                  SizedBox(
                    width: double.infinity,
                    height: 62,
                    child: ElevatedButton(
                      onPressed: _isProcessing ? null : updateInterests,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shadowColor: Colors.black.withOpacity(0.25),
                        elevation: 4,
                      ),
                      child: _isProcessing
                          ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              widget.isFirstTimeSetup ? 'Continue' : 'Update Interests',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: Colors.white,
                                fontFamily: 'GilroyBold',
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                  if (widget.isFirstTimeSetup) ...[
                    const SizedBox(height: 16),
                    Center(
                      child: Text(
                        'Selected interests: ${_selectedHashtags.length}/4 minimum',
                        style: TextStyle(
                          color: _selectedHashtags.length >= 4 
                            ? Colors.green 
                            : theme.colorScheme.onSurface.withOpacity(0.6),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    
                    // TESTING ONLY: Quick Skip Button
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 40,
                      child: OutlinedButton(
                        onPressed: () async {
                          // Skip 4 interests validation and quickly proceed
                          await NavigationService.saveProfileCompletionStatus(true);
                          
                          // Get user mode
                          final prefs = await SharedPreferences.getInstance();
                          final userMode = prefs.getString('user_mode') ?? 'spectator';
                          
                          if (mounted) {
                            // Navigate to appropriate screen based on user mode
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (context) => userMode == 'creator' 
                                  ? const CreatorMainScreen() 
                                  : HomeScreen(),
                              ),
                            );
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.grey),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'TESTING: Skip Validation & Continue',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
