import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'dart:math' as math;
import 'package:provider/provider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/widgets/hashtag/ExplorableHashtagButton.dart';
import 'package:pov/widgets/common/localized_text.dart';
import 'package:pov/utils/app_strings.dart';

class ExploreInterestsScreen extends StatefulWidget {
  const ExploreInterestsScreen({super.key});

  @override
  State<ExploreInterestsScreen> createState() => _ExploreInterestsScreenState();
}

class _ExploreInterestsScreenState extends State<ExploreInterestsScreen> with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  
  bool _isLoading = true;
  List<String> _allHashtags = [];
  List<String> _filteredHashtags = [];
  Set<String> _userInterests = {};
  Map<String, int> _categoryCount = {};
  
  // Categories for organizing interests
  final Map<String, List<String>> _categories = {
    'Entertainment': ['music', 'movies', 'gaming', 'art'],
    'Lifestyle': ['food', 'travel', 'fashion', 'fitness', 'photography'],
    'Knowledge': ['technology', 'science', 'education', 'business', 'coding'],
    'Hobbies': ['writing', 'dance', 'cooking', 'pets'],
    'Nature': ['nature', 'health', 'sports', 'design', 'books'],
  };

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
      _userInterests = profileProvider.interests.map((i) => i.name).toSet();

      // TODO: Replace with actual API call to get all available hashtags
      _allHashtags = [
        'technology', 'art', 'music', 'sports', 'food', 'travel',
        'fashion', 'science', 'books', 'movies', 'gaming', 'fitness',
        'photography', 'design', 'business', 'education', 'health',
        'nature', 'pets', 'coding', 'writing', 'dance', 'cooking'
      ];

      // Calculate category counts
      _categoryCount.clear();
      for (var category in _categories.keys) {
        _categoryCount[category] = _categories[category]!
            .where((interest) => _userInterests.contains(interest))
            .length;
      }

      _filterHashtags('');
      _animationController.forward();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: LocalizedText(AppStrings.failedToLoadInterestsMessage),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _filterHashtags(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredHashtags = List.from(_allHashtags);
      } else {
        _filteredHashtags = _allHashtags
            .where((hashtag) => hashtag.toLowerCase().contains(query.toLowerCase()))
            .toList();
      }
    });
  }

  Future<void> _addInterest(String interest) async {
    try {
      final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
      final payload = {
        'add_interests': [interest],
        'remove_interests': []
      };

      final success = await profileProvider.addRemoveInterest(payload);

      if (success) {
        setState(() {
          _userInterests.add(interest);
          // Update category counts
          for (var category in _categories.entries) {
            if (category.value.contains(interest)) {
              _categoryCount[category.key] = (_categoryCount[category.key] ?? 0) + 1;
            }
          }
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Added #$interest to your interests'),
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () => _removeInterest(interest),
              ),
            ),
          );
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to add #$interest'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  Future<void> _removeInterest(String interest) async {
    try {
      final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
      final payload = {
        'add_interests': [],
        'remove_interests': [interest]
      };

      final success = await profileProvider.addRemoveInterest(payload);

      if (success) {
        setState(() {
          _userInterests.remove(interest);
          // Update category counts
          for (var category in _categories.entries) {
            if (category.value.contains(interest)) {
              _categoryCount[category.key] = (_categoryCount[category.key] ?? 1) - 1;
            }
          }
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to remove #$interest'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  void _onExplore(String hashtag) {
    // TODO: Navigate to hashtag exploration page
    print('Exploring #$hashtag');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Sliver app bar with search field
          SliverAppBar(
            expandedHeight: 180.0,
            floating: true,
            pinned: true,
            elevation: 0,
            backgroundColor: theme.scaffoldBackgroundColor,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      theme.colorScheme.primary.withOpacity(0.1),
                      theme.scaffoldBackgroundColor,
                    ],
                  ),
                ),
                child: SafeArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LocalizedText(
                              AppStrings.exploreInterests,
                              style: theme.textTheme.headlineMedium?.copyWith(
                                color: theme.colorScheme.onSurface,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Discover new interests and personalize your experience',
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: theme.colorScheme.onSurface.withOpacity(0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: TextField(
                          controller: _searchController,
                          focusNode: _searchFocusNode,
                          decoration: InputDecoration(
                            hintText: 'Search interests...',
                            prefixIcon: const Icon(Icons.search),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(30),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: theme.colorScheme.surface,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                          ),
                          onChanged: _filterHashtags,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Main content
          if (_isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_searchController.text.isEmpty)
            // Show categorized interests when not searching
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final category = _categories.keys.elementAt(index);
                    final interests = _categories[category]!;
                    final count = _categoryCount[category] ?? 0;
                    
                    return FadeTransition(
                      opacity: _fadeAnimation,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              children: [
                                Text(
                                  category,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    count.toString(),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 12,
                            children: interests.map((interest) {
                              final isAdded = _userInterests.contains(interest);
                              return ExplorableHashtagButton(
                                hashtag: interest,
                                isAdded: isAdded,
                                onExplore: () => _onExplore(interest),
                                onAdd: isAdded ? null : (h) => _addInterest(h),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    );
                  },
                  childCount: _categories.length,
                ),
              ),
            )
          else
            // Show search results
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: _filteredHashtags.isEmpty
                  ? SliverFillRemaining(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 48,
                              color: theme.colorScheme.onSurface.withOpacity(0.5),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No interests found',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: theme.colorScheme.onSurface.withOpacity(0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : SliverWrap(
                      spacing: 8,
                      runSpacing: 12,
                      children: _filteredHashtags.map((hashtag) {
                        final isAdded = _userInterests.contains(hashtag);
                        return ExplorableHashtagButton(
                          hashtag: hashtag,
                          isAdded: isAdded,
                          onExplore: () => _onExplore(hashtag),
                          onAdd: isAdded ? null : (h) => _addInterest(h),
                        );
                      }).toList(),
                    ),
            ),
        ],
      ),
    );
  }
}

class SliverWrap extends SliverGrid {
  SliverWrap({
    super.key,
    required double spacing,
    required double runSpacing,
    required List<Widget> children,
  }) : super(
    delegate: SliverChildListDelegate(children),
    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 200.0,
      mainAxisSpacing: runSpacing,
      crossAxisSpacing: spacing,
      childAspectRatio: 3.0,
    ),
  );
} 