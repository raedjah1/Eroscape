import 'package:flutter/material.dart';
import 'package:pov/widgets/form/GeneralTextFormField.dart'; // Import GeneralTextFormField
import 'package:pov/widgets/hashtag/HashtagButton.dart'; // Import HashtagButton
import 'package:pov/widgets/buttons/GenericButton.dart'; // Import GenericButton

class HashtagScreen extends StatefulWidget {
  @override
  _HashtagScreenState createState() => _HashtagScreenState();
}

class _HashtagScreenState extends State<HashtagScreen> {
  final TextEditingController _hashtagController = TextEditingController();
  final List<String> _selectedHashtags = [];
  final List<String> _trendingHashtags = [
    'callofduty',
    'influencerlifestyle',
    'vrgaming',
    'physics',
    'snowboarding',
    'yoga',
    'dance',


  ];

  void _toggleHashtag(String hashtag) {
    setState(() {
      if (_selectedHashtags.contains(hashtag)) {
        _selectedHashtags.remove(hashtag);
      } else {
        _selectedHashtags.add(hashtag);
      }
    });
  }

  void _addHashtag(String hashtag) {
    setState(() {
      if (!_trendingHashtags.contains(hashtag)) {
        _trendingHashtags.add(hashtag);
      }
      _toggleHashtag(hashtag);
    });
  }

  void _continue() {
    // Add your API integration to send selected hashtags
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => NextScreen()), // Replace with the next screen
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 50),
              Center(
                child: Text(
                  'Pick a few hashtags',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: Text(
                  'This will help us give recommendations relevant to you',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 30),
              GeneralTextFormField(
                TextController: _hashtagController,
                hintText: 'Search Hashtags',
                radius: 8,
                height: 50,
                addHashtagPrefixWidgets: true,
                hashtags: _selectedHashtags,
                onHashtagEntered: _addHashtag,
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
                children: _trendingHashtags.map((hashtag) {
                  final isSelected = _selectedHashtags.contains(hashtag);
                  return HashtagButton(
                    hashtag: hashtag,
                    onPressed: () => _toggleHashtag(hashtag),
                    color: isSelected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.surface,
                  );
                }).toList(),
              ),
              const Spacer(),
              Center(
                child: GenericButton(
                  action: _continue,
                  color: theme.colorScheme.primary,
                  child: Text(
                    'Continue',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onPrimary,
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
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: Text('Next Screen')),
    );
  }
}
