import 'package:flutter/material.dart';
import 'SearchResultList.dart';
class SearchBarOverlay extends StatelessWidget {
  final VoidCallback onClose;

  const SearchBarOverlay({super.key, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface.withOpacity(0.99), // Dim background
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: onClose,
        ),
        title: TextField(
          autofocus: true,  // Focus on search bar automatically
          style: TextStyle(
            fontSize: 18, 
            color: theme.colorScheme.onSurface,
            fontFamily: 'GilroyRegular',
            height: 1.3,
            fontFamilyFallback: [
              'Apple Color Emoji', 
              'Segoe UI Emoji', 
              'Noto Color Emoji', 
              'Android Emoji', 
              'EmojiSymbols'
            ],
          ),
          // Enable emoji keyboard support
          keyboardType: TextInputType.text,
          decoration: InputDecoration(
            hintText: 'Search...',
            hintStyle: TextStyle(
              color: theme.colorScheme.onSurface.withOpacity(0.6),
              fontFamily: 'GilroyRegular',
              fontFamilyFallback: [
                'Apple Color Emoji', 
                'Segoe UI Emoji', 
                'Noto Color Emoji', 
                'Android Emoji', 
                'EmojiSymbols'
              ],
            ),
            border: InputBorder.none,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filter',  // Filter options
            onPressed: () {
              // Add filter logic here
            },
          )
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Display suggestions or results based on search input
          Expanded(
            child: _buildSearchResults(context),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults(BuildContext context) {
    // Example of grouped search results
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        _buildSectionHeader('Creators'),
        _buildResultItem(context, 'John Doe', 'Creator', Icons.person),
        _buildResultItem(context, 'Jane Smith', 'Creator', Icons.person),
        const Divider(),
        _buildSectionHeader('Videos'),
        _buildResultItem(context, 'Basketball Highlights', 'Video', Icons.videocam),
        _buildResultItem(context, 'Cooking with Sara', 'Video', Icons.videocam),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildResultItem(BuildContext context, String title, String subtitle, IconData icon) {
    return ListTile(
      leading: Icon(icon, size: 32),
      title: Text(title),
      subtitle: Text(subtitle),
      onTap: () {
        // Handle item click
      },
    );
  }
}
