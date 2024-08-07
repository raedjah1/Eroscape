import 'dart:async';
import 'package:flutter/material.dart';
import 'package:pov/services/api/profile_service.dart';
import 'package:pov/widgets/hashtag/HashtagButton.dart';
import 'package:pov/widgets/buttons/GenericButton.dart';
import '../../models/hashtag.dart';
import '../../services/api/api_integration_service.dart';
import 'package:pov/widgets/buttons/buttons_styles.dart'; // Import button styles

class HashtagScreen extends StatefulWidget {
  final APIIntegrationService apiService;

  const HashtagScreen({super.key, required this.apiService});

  @override
  _HashtagScreenState createState() => _HashtagScreenState();
}

class _HashtagScreenState extends State<HashtagScreen> {
  final TextEditingController _hashtagController = TextEditingController();
  final List<String> _selectedHashtags = [];
  List<HashTag> _trendingHashtags = [];
  List<HashTag> _searchResults = [];
  late ProfileService profileService;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    profileService = widget.apiService.profileService;
    fetchTrendingHashtags();
  }

  // Fetch trending hashtags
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

  // Handle search input changes with debouncing
  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      searchInterests(query);
    });
  }

  // Search for interests based on user input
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

  // Update user's interests on the backend
  Future<void> updateInterests() async {
    try {
      bool success = await profileService.addRemoveInterest(_selectedHashtags);
      if (success) {
        print("Interests updated successfully");
        // Navigate to the next screen or show a success message
      } else {
        print("Failed to update interests");
      }
    } catch (error) {
      print("Failed to update interests: $error");
    }
  }

  // Toggle selection of a hashtag
  void _toggleHashtag(String hashtag) {
    setState(() {
      if (_selectedHashtags.contains(hashtag)) {
        _selectedHashtags.remove(hashtag);
      } else {
        _selectedHashtags.add(hashtag);
      }
    });
  }

  // Add a hashtag and update trending if necessary
  void _addHashtag(String hashtag) {
    setState(() {
      if (!_selectedHashtags.contains(hashtag)) {
        _selectedHashtags.add(hashtag);
      }
      if (_trendingHashtags.every((element) => element.name != hashtag)) {
        _trendingHashtags.add(HashTag(name: hashtag));
      }
    });
  }

  // Proceed to the next screen if the minimum number of hashtags is selected
  void _continue() {
    if (_selectedHashtags.length >= 4) {
      updateInterests();
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => NextScreen()), // Replace with the next screen
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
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
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search Hashtags',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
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
                'Trending Hashtags',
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
              const Spacer(),
              Center(
                child: SizedBox(
                  width: double.infinity,
                  height: 62,
                  child: ElevatedButton(
                    onPressed: _selectedHashtags.length >= 4 ? _continue : () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shadowColor: Colors.black.withOpacity(0.25),
                      elevation: 4,
                    ),
                    child: Text(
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

