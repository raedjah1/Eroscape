import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shimmer/shimmer.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/widgets/hashtag/ExplorableHashtagButton.dart';
import 'package:pov/widgets/common/localized_text.dart';
import 'package:pov/widgets/common/EmptyStateWidget.dart';
import 'package:pov/widgets/network/NetworkErrorWidget.dart';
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
  bool _hasError = false;
  String _errorMessage = '';
  List<String> _allHashtags = [];
  List<String> _filteredHashtags = [];
  Set<String> _userInterests = {};
  Map<String, int> _categoryCount = {};
  bool _isKeyboardVisible = false;
  bool _isSearching = false;
  
  // Categories for organizing interests
  final Map<String, List<String>> _categories = {
    'Entertainment': ['music', 'movies', 'gaming', 'art', 'comedy'],
    'Lifestyle': ['food', 'travel', 'fashion', 'fitness', 'photography'],
    'Knowledge': ['technology', 'science', 'education', 'business', 'coding'],
    'Hobbies': ['writing', 'dance', 'cooking', 'pets', 'crafts'],
    'Sports & Outdoors': ['sports', 'nature', 'hiking', 'yoga', 'running'],
  };
  
  // Minimum required selections
  final int _minRequiredInterests = 4;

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
    
    _searchController.addListener(_onSearchChanged);
    _loadData();
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
      _userInterests = profileProvider.interests.map((i) => i.name).toSet();

      // TODO: Replace with actual API call to get all available hashtags
      _allHashtags = [
        'technology', 'art', 'music', 'sports', 'food', 'travel',
        'fashion', 'science', 'books', 'movies', 'gaming', 'fitness',
        'photography', 'design', 'business', 'education', 'health',
        'nature', 'pets', 'coding', 'writing', 'dance', 'cooking',
        'comedy', 'hiking', 'yoga', 'crafts', 'running'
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
      setState(() {
        _hasError = true;
        _errorMessage = 'Failed to load interests. Please try again.';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged() {
    _filterHashtags(_searchController.text);
    setState(() {
      _isSearching = _searchController.text.isNotEmpty;
    });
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

  Future<void> _toggleInterest(String interest) async {
    final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
    final bool isCurrentlySelected = _userInterests.contains(interest);
    
    // Check if removing this would bring us below minimum (only if already have minimum)
    if (isCurrentlySelected && _userInterests.length <= _minRequiredInterests && _userInterests.length >= _minRequiredInterests) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('You need at least $_minRequiredInterests interests selected'),
        ),
      );
      return;
    }
    
    try {
      final payload = {
        'add_interests': isCurrentlySelected ? [] : [interest],
        'remove_interests': isCurrentlySelected ? [interest] : []
      };

      final success = await profileProvider.addRemoveInterest(payload);

      if (success) {
        setState(() {
          if (isCurrentlySelected) {
            _userInterests.remove(interest);
          } else {
            _userInterests.add(interest);
          }
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(isCurrentlySelected 
                ? 'Removed #$interest from your interests' 
                : 'Added #$interest to your interests'),
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () => _toggleInterest(interest),
              ),
            ),
          );
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isCurrentlySelected 
              ? 'Failed to remove #$interest' 
              : 'Failed to add #$interest'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  bool get _hasSelectedEnoughInterests => _userInterests.length >= _minRequiredInterests;

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const _LoadingScreen();
    }

    if (_hasError) {
      return _ErrorScreen(
        message: _errorMessage,
        onRetry: _loadData,
      );
    }

    return Scaffold(
      appBar: _buildAppBar(),
      body: _isSearching
          ? _buildSearchResults()
          : _buildCategorizedInterests(),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  AppBar _buildAppBar() {
    final theme = Theme.of(context);
    
    return AppBar(
      title: const LocalizedText(AppStrings.exploreInterests),
      backgroundColor: theme.scaffoldBackgroundColor,
      elevation: 0,
      leading: IconButton(
        icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface),
        onPressed: () => Navigator.of(context).pop(),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: _SearchBar(
            controller: _searchController,
            focusNode: _searchFocusNode,
            onClear: () {
              _searchController.clear();
              _filterHashtags('');
              setState(() {
                _isSearching = false;
              });
            },
          ),
        ),
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_filteredHashtags.isEmpty) {
      return Center(
        child: EmptyStateWidget(
          icon: Icons.search_off,
          message: 'No Results Found',
          secondaryMessage: 'We couldn\'t find any interests matching "${_searchController.text}"',
          actionText: 'Clear Search',
          onAction: () {
            _searchController.clear();
            _filterHashtags('');
            setState(() {
              _isSearching = false;
            });
          },
        ),
      );
    }

    return AnimationLimiter(
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 2.5,
        ),
        itemCount: _filteredHashtags.length,
        itemBuilder: (context, index) {
          final interest = _filteredHashtags[index];
          final isSelected = _userInterests.contains(interest);
          
          return AnimationConfiguration.staggeredGrid(
            position: index,
            duration: const Duration(milliseconds: 300),
            columnCount: 2,
            child: ScaleAnimation(
              child: FadeInAnimation(
                child: _InterestCard(
                  interest: interest,
                  isSelected: isSelected,
                  onTap: () => _toggleInterest(interest),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCategorizedInterests() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _categories.length,
      itemBuilder: (context, index) {
        final category = _categories.keys.elementAt(index);
        final interests = _categories[category]!;
        
        return _CategorySection(
          title: category,
          interests: interests,
          selectedInterests: _userInterests,
          onToggleInterest: _toggleInterest,
        ).animate().fadeIn(duration: 300.ms, delay: (100 * index).ms);
      },
    );
  }

  Widget _buildBottomBar() {
    final theme = Theme.of(context);
    final selectedCount = _userInterests.length;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$selectedCount interests selected',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (!_hasSelectedEnoughInterests)
                    Text(
                      'Please select at least $_minRequiredInterests interests',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: _hasSelectedEnoughInterests ? () {
                Navigator.of(context).pop();
              } : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(50),
                ),
                elevation: 0,
              ),
              child: Text(
                'Done',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onClear;

  const _SearchBar({
    required this.controller,
    required this.focusNode,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return TextField(
      controller: controller,
      focusNode: focusNode,
      style: theme.textTheme.bodyMedium,
      decoration: InputDecoration(
        hintText: 'Search interests...',
        filled: true,
        fillColor: theme.colorScheme.surface,
        prefixIcon: const Icon(Icons.search),
        suffixIcon: controller.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear),
                onPressed: onClear,
              )
            : null,
        contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(50),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(50),
          borderSide: BorderSide(color: theme.colorScheme.outline.withOpacity(0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(50),
          borderSide: BorderSide(color: theme.colorScheme.primary),
        ),
      ),
      textInputAction: TextInputAction.search,
    );
  }
}

class _CategorySection extends StatelessWidget {
  final String title;
  final List<String> interests;
  final Set<String> selectedInterests;
  final Function(String) onToggleInterest;

  const _CategorySection({
    required this.title,
    required this.interests,
    required this.selectedInterests,
    required this.onToggleInterest,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    // Count selected interests in this category
    final int selectedCount = interests
        .where((interest) => selectedInterests.contains(interest))
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12, top: 8),
          child: Row(
            children: [
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$selectedCount/${interests.length}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 2.5,
          ),
          itemCount: interests.length,
          itemBuilder: (context, index) {
            final interest = interests[index];
            final isSelected = selectedInterests.contains(interest);
            
            return _InterestCard(
              interest: interest,
              isSelected: isSelected,
              onTap: () => onToggleInterest(interest),
            );
          },
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _InterestCard extends StatelessWidget {
  final String interest;
  final bool isSelected;
  final VoidCallback onTap;

  const _InterestCard({
    required this.interest,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          decoration: BoxDecoration(
            color: isSelected
                ? theme.colorScheme.primary.withOpacity(0.1)
                : theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outline.withOpacity(0.3),
              width: 1.5,
            ),
          ),
          child: Stack(
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    '#$interest',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurface,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (isSelected)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: theme.colorScheme.primary,
                    ),
                    child: Icon(
                      Icons.check,
                      size: 12,
                      color: theme.colorScheme.onPrimary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const LocalizedText(AppStrings.exploreInterests),
      ),
      body: Column(
        children: [
          const SizedBox(height: 16),
          Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: Shimmer.fromColors(
              baseColor: Colors.grey[300]!,
              highlightColor: Colors.grey[100]!,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: 4,
                itemBuilder: (context, categoryIndex) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 120,
                        height: 24,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 16),
                      GridView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        shrinkWrap: true,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 2.5,
                        ),
                        itemCount: 4,
                        itemBuilder: (context, index) {
                          return Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorScreen extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorScreen({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const LocalizedText(AppStrings.exploreInterests),
      ),
      body: NetworkErrorWidget(
        onRetry: onRetry,
        message: message,
        title: 'Connection Error',
      ),
    );
  }
} 