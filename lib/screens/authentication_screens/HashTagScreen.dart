import 'dart:async';
import 'package:flutter/material.dart';
import 'package:pov/screens/spectator_screens/home_screen.dart';
import 'package:pov/services/api/profile_service.dart';
import 'package:pov/widgets/hashtag/HashtagButton.dart';
import '../../models/hashtag.dart';
import '../../services/api/api_integration_service.dart';

class HashtagScreen extends StatefulWidget {
  final APIIntegrationService apiService;

  const HashtagScreen({super.key, required this.apiService});

  @override
  _HashtagScreenState createState() => _HashtagScreenState();
}

class _HashtagScreenState extends State<HashtagScreen> {
  final TextEditingController _hashtagController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final List<String> _selectedHashtags = [];
  List<HashTag> _trendingHashtags = [];
  List<HashTag> _searchResults = [];
  late ProfileService profileService;
  Timer? _debounce;
  bool _showError = false;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    profileService = widget.apiService.profileService;
    fetchTrendingHashtags();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    setState(() {});
  }

  Future<void> fetchTrendingHashtags() async {
    try {
      List<HashTag> fetchedInterests = await profileService.getInterests();
      setState(() {
        _trendingHashtags = fetchedInterests.take(8).toList(); // First 8 interests
      });
    } catch (error) {
      print("Failed to load interests: $error");
    }
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      searchInterests(query);
    });
  }

  Future<void> searchInterests(String query) async {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
      });
      return;
    }
    try {
      List<HashTag> searchedInterests = await profileService.searchInterests(query);
      setState(() {
        _searchResults = searchedInterests;
      });
    } catch (error) {
      print("Failed to search interests: $error");
    }
  }

  Future<void> updateInterests() async {
    try {
      setState(() {
        _showError = false;
        _isProcessing = true;  // Show loading state
      });

      Map<String, dynamic> payload = {
        'add_interests': _selectedHashtags,
        'remove_interests': []
      };

      bool success = await profileService.addRemoveInterest(payload);
      if (success) {
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => HomeScreen()),
            (route) => false,
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Failed to update interests. Please try again.',
                style: TextStyle(color: Colors.white),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: ${error.toString()}',
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;  // Hide loading state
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

  void _continue() async {
    if (_selectedHashtags.length >= 4) {
      await updateInterests();
    } else {
      setState(() {
        _showError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: SingleChildScrollView( // Use SingleChildScrollView to avoid RenderFlex issues
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 50),
                Center(
                  child: Text(
                    'Choose Your Interests',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    'Select at least 4 hashtags to get personalized recommendations',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 30),
                TextField(
                  controller: _hashtagController,
                  focusNode: _focusNode,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Search Hashtags',
                    filled: true,
                    fillColor: theme.colorScheme.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                    prefixIcon: Icon(
                      Icons.search,
                      color: _focusNode.hasFocus ? theme.colorScheme.primary : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                if (_searchResults.isNotEmpty)
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _searchResults.map((interest) {
                      final isSelected = _selectedHashtags.contains(interest.name);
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
                Text(
                  'Popular Hashtags',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _trendingHashtags.map((interest) {
                    final isSelected = _selectedHashtags.contains(interest.name);
                    return HashtagButton(
                      hashtag: interest.name,
                      onPressed: () => _toggleHashtag(interest.name),
                      color: isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.surface,
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                if (_showError)
                  Center(
                    child: Text(
                      'Please select at least 4 hashtags',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                const SizedBox(height: 220),
                Center(
                  child: SizedBox(
                    width: double.infinity,
                    height: 62,
                    child: ElevatedButton(
                      onPressed: _selectedHashtags.length >= 4 ? _continue : () {
                        setState(() {
                          _showError = true;
                        });
                      },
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
                              'Continue',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: Colors.white,
                                fontFamily: 'GilroyBold',
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class NextScreen extends StatelessWidget {
  const NextScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: Text('Next Screen')),
    );
  }
}
