import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'dart:math' as math;
import 'package:provider/provider.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shimmer/shimmer.dart';
import 'package:auto_size_text/auto_size_text.dart';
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
  late KeyboardVisibilityController _keyboardVisibilityController;
  
  bool _isLoading = true;
  List<String> _allHashtags = [];
  List<String> _filteredHashtags = [];
  Set<String> _userInterests = {};
  Map<String, int> _categoryCount = {};
  bool _isKeyboardVisible = false;
  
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
    
    // Initialize keyboard visibility controller
    _keyboardVisibilityController = KeyboardVisibilityController();
    _keyboardVisibilityController.onChange.listen((bool visible) {
      if (mounted) {
        setState(() {
          _isKeyboardVisible = visible;
          // If keyboard appears, unfocus to allow manual dismissal
          if (visible && !_searchFocusNode.hasFocus) {
            FocusScope.of(context).requestFocus(_searchFocusNode);
          }
        });
      }
    });
    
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
    
    return GestureDetector(
      onTap: () {
        // Dismiss keyboard when tapping outside of text field
        if (_isKeyboardVisible) {
          FocusScope.of(context).unfocus();
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: CustomScrollView(
          // We'll use AlwaysScrollableScrollPhysics to ensure pull-to-refresh works
          physics: const AlwaysScrollableScrollPhysics(),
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
                          padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 8.h),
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
                              SizedBox(height: 8.h),
                              AutoSizeText(
                                'Discover new interests and personalize your experience',
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: theme.colorScheme.onSurface.withOpacity(0.7),
                                ),
                                maxLines: 2,
                                minFontSize: 12,
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16.w),
                          child: TextField(
                            controller: _searchController,
                            focusNode: _searchFocusNode,
                            decoration: InputDecoration(
                              hintText: 'Search interests...',
                              prefixIcon: const Icon(Icons.search),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30.r),
                                borderSide: BorderSide.none,
                              ),
                              filled: true,
                              fillColor: theme.colorScheme.surface,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 20.w,
                                vertical: 10.h,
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
              SliverFillRemaining(
                child: ShimmerLoadingIndicator(),
              )
            else if (_searchController.text.isEmpty)
              // Show categorized interests when not searching
              SliverPadding(
                padding: EdgeInsets.all(16.w),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final category = _categories.keys.elementAt(index);
                      final interests = _categories[category]!;
                      final count = _categoryCount[category] ?? 0;
                      
                      return CategorySection(
                        animation: _fadeAnimation,
                        category: category,
                        count: count,
                        interests: interests,
                        userInterests: _userInterests,
                        onExplore: _onExplore,
                        onAdd: _addInterest,
                      );
                    },
                    childCount: _categories.length,
                  ),
                ),
              )
            else
              // Show search results
              SliverPadding(
                padding: EdgeInsets.all(16.w),
                sliver: _filteredHashtags.isEmpty
                    ? SliverFillRemaining(
                        child: EmptySearchResults(),
                      )
                    : SliverAnimatedGrid(),
              ),
          ],
        ),
      ),
    );
  }
}

// Widget to display category sections
class CategorySection extends StatelessWidget {
  final Animation<double> animation;
  final String category;
  final int count;
  final List<String> interests;
  final Set<String> userInterests;
  final Function(String) onExplore;
  final Function(String) onAdd;

  const CategorySection({
    Key? key,
    required this.animation,
    required this.category,
    required this.count,
    required this.interests,
    required this.userInterests,
    required this.onExplore,
    required this.onAdd,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return FadeTransition(
      opacity: animation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(vertical: 12.h),
            child: Row(
              children: [
                Text(
                  category,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                SizedBox(width: 8.w),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 8.w,
                    vertical: 2.h,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12.r),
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
          AnimationLimiter(
            child: Wrap(
              spacing: 8.w,
              runSpacing: 12.h,
              children: List.generate(
                interests.length,
                (index) {
                  final interest = interests[index];
                  final isAdded = userInterests.contains(interest);
                  
                  return AnimationConfiguration.staggeredGrid(
                    position: index,
                    duration: const Duration(milliseconds: 375),
                    columnCount: 3, // Approximate number of items per row
                    child: ScaleAnimation(
                      child: FadeInAnimation(
                        child: ExplorableHashtagButton(
                          hashtag: interest,
                          isAdded: isAdded,
                          onExplore: () => onExplore(interest),
                          onAdd: isAdded ? null : (h) => onAdd(h),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          SizedBox(height: 24.h),
        ],
      ),
    );
  }
}

// Loading indicator with shimmer effect
class ShimmerLoadingIndicator extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category title shimmer
            Container(
              width: 120.w,
              height: 24.h,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
            SizedBox(height: 16.h),
            
            // Hashtag buttons shimmer
            Wrap(
              spacing: 8.w,
              runSpacing: 12.h,
              children: List.generate(
                6,
                (index) => Container(
                  width: 80.w + (index % 3) * 20.w, // Varied widths
                  height: 36.h,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18.r),
                  ),
                ),
              ),
            ),
            
            SizedBox(height: 32.h),
            
            // Another category title
            Container(
              width: 150.w,
              height: 24.h,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
            SizedBox(height: 16.h),
            
            // More hashtag buttons
            Wrap(
              spacing: 8.w,
              runSpacing: 12.h,
              children: List.generate(
                8,
                (index) => Container(
                  width: 90.w + (index % 3) * 20.w, // Varied widths
                  height: 36.h,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18.r),
                  ),
                ),
              ),
            ),
            
            // Add a third category
            SizedBox(height: 32.h),
            Container(
              width: 130.w,
              height: 24.h,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
            SizedBox(height: 16.h),
            
            // More hashtag buttons
            Wrap(
              spacing: 8.w,
              runSpacing: 12.h,
              children: List.generate(
                5,
                (index) => Container(
                  width: 100.w + (index % 4) * 15.w, // Varied widths
                  height: 36.h,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18.r),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Empty search results widget
class EmptySearchResults extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 48.sp,
            color: theme.colorScheme.onSurface.withOpacity(0.5),
          ),
          SizedBox(height: 16.h),
          Text(
            'No interests found',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'Try a different search term',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.5),
            ),
          ),
        ],
      ),
    );
  }
}

// Animated grid for search results
class SliverAnimatedGrid extends StatelessWidget {
  const SliverAnimatedGrid({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final _ExploreInterestsScreenState state = context.findAncestorStateOfType<_ExploreInterestsScreenState>()!;
    
    return SliverGrid(
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 180.w,
        mainAxisSpacing: 12.h,
        crossAxisSpacing: 8.w,
        childAspectRatio: 3.0,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final hashtag = state._filteredHashtags[index];
          final isAdded = state._userInterests.contains(hashtag);

          return AnimationConfiguration.staggeredGrid(
            position: index,
            duration: const Duration(milliseconds: 375),
            columnCount: (MediaQuery.of(context).size.width / 180.w).floor(),
            child: SlideAnimation(
              horizontalOffset: 50.0,
              child: FadeInAnimation(
                child: ExplorableHashtagButton(
                  hashtag: hashtag,
                  isAdded: isAdded,
                  onExplore: () => state._onExplore(hashtag),
                  onAdd: isAdded ? null : (h) => state._addInterest(h),
                ),
              ),
            ),
          );
        },
        childCount: state._filteredHashtags.length,
      ),
    );
  }
} 