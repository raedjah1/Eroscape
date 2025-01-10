import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pov/screens/spectator_screens/home_screen.dart';
import 'package:pov/providers/ProfileProvider.dart';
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
  Timer? _debounce;
  bool _showError = false;
  bool _isProcessing = false;
  bool _isSearching = false;
  bool _isTrendingLoading = true;
  String? _trendingError;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
    fetchTrendingHashtags();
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
    setState(() {
      _isTrendingLoading = true;
      _trendingError = null;
    });

    try {
      List<HashTag> fetchedInterests =
          await Provider.of<ProfileProvider>(context, listen: false)
              .getPopularInterests();
      print("Fetched interests: ${fetchedInterests.length}");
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
      print("Failed to load interests: $error");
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
    try {
      setState(() {
        _showError = false;
        _isProcessing = true; // Show loading state
      });

      Map<String, dynamic> payload = {
        'add_interests': _selectedHashtags,
        'remove_interests': []
      };

      bool success = await Provider.of<ProfileProvider>(context, listen: false)
          .addRemoveInterest(payload);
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
          _isProcessing = false; // Hide loading state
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

  Widget _buildTrendingSection(ThemeData theme) {
    if (_isTrendingLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20.0),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_trendingError != null) {
      return Center(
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
      );
    }

    return Column(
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
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        // Use SingleChildScrollView to handle overflow when keyboard appears
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header section
                _buildHeader(theme),

                // Search field
                _buildSearchField(theme),
                const SizedBox(height: 20),

                // Search results section
                if (_searchResults.isNotEmpty) _buildSearchResults(theme),
                const SizedBox(height: 20),

                // Trending hashtags section
                _buildTrendingSection(theme),
                const SizedBox(height: 20),

                // Error message if not enough hashtags selected
                if (_showError) _buildErrorMessage(theme),
                const SizedBox(height: 220),

                // Continue button
                _buildContinueButton(theme),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Builds the header section with title and subtitle
  Widget _buildHeader(ThemeData theme) {
    return Column(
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
      ],
    );
  }

  // Builds the search field with loading indicator
  Widget _buildSearchField(ThemeData theme) {
    return TextField(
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
        contentPadding:
            const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        prefixIcon: Icon(
          Icons.search,
          color: _focusNode.hasFocus
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurface,
        ),
        suffixIcon: _isSearching
            ? const Padding(
                padding: EdgeInsets.all(12.0),
                child: SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                ),
              )
            : null,
      ),
    );
  }

  // Builds the search results section with hashtag buttons
  Widget _buildSearchResults(ThemeData theme) {
    return Wrap(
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
    );
  }

  // Builds the error message when not enough hashtags are selected
  Widget _buildErrorMessage(ThemeData theme) {
    return Center(
      child: Text(
        'Please select at least 4 hashtags',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: Colors.red,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // Builds the continue button with loading state
  Widget _buildContinueButton(ThemeData theme) {
    return Center(
      child: SizedBox(
        width: double.infinity,
        height: 62,
        child: ElevatedButton(
          onPressed: _selectedHashtags.length >= 4
              ? _continue
              : () {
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
    );
  }
}
