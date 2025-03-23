import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shimmer/shimmer.dart';
import 'package:provider/provider.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';
import 'package:pov/widgets/common/EmptyStateWidget.dart';
import 'package:pov/widgets/network/NetworkErrorWidget.dart';
import 'package:pov/providers/EchoChambersProvider.dart';
import 'package:pov/services/echo_chambers_service.dart';
import 'package:pov/models/echo_chambers/discussion_topic.dart';
import 'package:pov/models/echo_chambers/post.dart';
import 'package:pov/models/echo_chambers/user.dart';
import 'package:pov/models/echo_chambers/reaction.dart';
import 'package:pov/models/echo_chambers/media_attachment.dart';
import 'dart:ui';

class EchoChambersScreen extends StatefulWidget {
  const EchoChambersScreen({super.key});

  @override
  State<EchoChambersScreen> createState() => _EchoChambersScreenState();
}

class _EchoChambersScreenState extends State<EchoChambersScreen> with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  final Set<int> _selectedHashtags = {};
  late AnimationController _animationController;
  bool _showBackToTopButton = false;
  late ScrollController _scrollController;
  
  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scrollController = ScrollController();
    _scrollController.addListener(_scrollListener);
    
    // Debug print for initialization
    print("Echo Chambers Screen - InitState called");
    
    // Initialize the EchoChambersProvider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      print("Echo Chambers Screen - Post frame callback");
      try {
        final provider = Provider.of<EchoChambersProvider>(context, listen: false);
        print("Echo Chambers Screen - Provider status: isInitialized=${provider.isInitialized}, isLoading=${provider.isLoading}");
        
        // Always fetch topics to ensure fresh data
        print("Echo Chambers Screen - Forcing topics refresh");
        provider.fetchTopics().then((_) {
          print("Echo Chambers Screen - Topics refreshed successfully");
        }).catchError((error) {
          print("Echo Chambers Screen - Error refreshing topics: $error");
        });
      } catch (e) {
        print("Echo Chambers Screen - Error accessing provider: $e");
      }
    });
  }

  void _scrollListener() {
    setState(() {
      _showBackToTopButton = _scrollController.offset >= 300;
    });
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _animationController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _isSearching = _searchController.text.isNotEmpty;
    });
  }

  void _scrollToTop() {
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Consumer<EchoChambersProvider>(
      builder: (context, provider, child) {
        print("Echo Chambers Screen - Building with provider status: isLoading=${provider.isLoading}, hasError=${provider.hasError}");
        
        if (provider.isLoading) {
          return const _LoadingScreen();
        }

        if (provider.hasError) {
          return _ErrorScreen(
            error: provider.errorMessage,
            onRetry: () => provider.fetchTopics(),
          );
        }

        final topics = _isSearching 
            ? provider.searchTopics(_searchController.text)
            : provider.topics;

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          body: Stack(
            children: [
              SafeArea(
                child: Column(
                  children: [
                    _buildTopNavBar(),
                    _buildSearchBar(),
                    _buildHashtagsSection(provider),
                    Expanded(
                      child: _isSearching 
                          ? _buildSearchResults(topics) 
                          : _buildTopicsList(topics),
                    ),
                  ],
                ),
              ),
              if (_showBackToTopButton)
                Positioned(
                  right: 20,
                  bottom: 20,
                  child: FloatingActionButton(
                    mini: true,
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: Colors.white,
                    onPressed: _scrollToTop,
                    child: const Icon(Icons.arrow_upward),
                  ).animate().fadeIn(duration: 200.ms),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTopNavBar() {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back, color: theme.iconTheme.color),
            onPressed: () => Navigator.of(context).pop(),
          ),
          const Expanded(
            child: LocalizedText(
              AppStrings.echoChambers,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.notifications_outlined, color: theme.iconTheme.color),
            onPressed: () {
              // Handle notifications
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    final theme = Theme.of(context);
    
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      height: 48,
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.dividerColor.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search topics...',
          prefixIcon: Icon(Icons.search, color: theme.iconTheme.color?.withOpacity(0.7)),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.clear, color: theme.iconTheme.color?.withOpacity(0.7)),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _isSearching = false;
                    });
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        ),
        style: theme.textTheme.bodyMedium,
      ),
    );
  }

  Widget _buildHashtagsSection(EchoChambersProvider provider) {
    final theme = Theme.of(context);
    // Extract unique tags from all topics
    final allTags = provider.topics.expand((topic) => topic.tags).toSet().toList();
    
    if (allTags.isEmpty) return const SizedBox.shrink();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 8),
          child: Text(
            'Popular Hashtags',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.secondary,
            ),
          ),
        ),
        Container(
          height: 46,
          margin: const EdgeInsets.only(bottom: 8),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: allTags.length,
            itemBuilder: (context, index) {
              final tag = allTags[index];
              final isSelected = _selectedHashtags.contains(index);
              
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FilterChip(
                  label: Text('#$tag'),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedHashtags.add(index);
                      } else {
                        _selectedHashtags.remove(index);
                      }
                    });
                  },
                  backgroundColor: theme.cardColor,
                  selectedColor: theme.colorScheme.primary.withOpacity(0.15),
                  checkmarkColor: theme.colorScheme.primary,
                  labelStyle: TextStyle(
                    color: isSelected 
                        ? theme.colorScheme.primary 
                        : theme.textTheme.bodyMedium?.color,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: isSelected 
                          ? theme.colorScheme.primary.withOpacity(0.5) 
                          : theme.dividerColor.withOpacity(0.5),
                      width: 1,
                    ),
                  ),
                ),
              ).animate().fadeIn(duration: 200.ms, delay: 30.ms * index);
            },
          ),
        ),
        const Divider(height: 1),
      ],
    );
  }

  Widget _buildTopicsList(List<DiscussionTopic> topics) {
    final theme = Theme.of(context);
    
    // Filter topics by selected hashtags if any
    List<DiscussionTopic> filteredTopics = topics;
    
    if (_selectedHashtags.isNotEmpty) {
      final selectedTags = _selectedHashtags
          .map((index) => topics.expand((topic) => topic.tags).toSet().toList()[index])
          .toSet();
      
      filteredTopics = topics.where((topic) {
        return topic.tags.any((tag) => selectedTags.contains(tag));
      }).toList();
    }
    
    if (filteredTopics.isEmpty) {
      return Center(
        child: EmptyStateWidget(
          icon: Icons.tag,
          message: 'No topics found',
          secondaryMessage: _selectedHashtags.isEmpty
              ? 'There are no discussion topics available'
              : 'No topics match the selected hashtags',
          actionText: _selectedHashtags.isEmpty ? 'Refresh' : 'Clear Filters',
          onActionPressed: () {
            if (_selectedHashtags.isEmpty) {
              Provider.of<EchoChambersProvider>(context, listen: false).fetchTopics();
            } else {
              setState(() {
                _selectedHashtags.clear();
              });
            }
          },
        ),
      );
    }
    
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.only(top: 12, bottom: 24),
      itemCount: filteredTopics.length,
      itemBuilder: (context, index) {
        final topic = filteredTopics[index];
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: DiscussionTopicCard(
            topic: topic,
            onTap: () => _navigateToDiscussionScreen(topic),
            onJoinTap: () => _handleJoinTopic(topic),
          ),
        ).animate().fadeIn(duration: 300.ms, delay: 50.ms * (index % 4));
      },
    );
  }

  Widget _buildSearchResults(List<DiscussionTopic> topics) {
    if (topics.isEmpty) {
      return Center(
        child: EmptyStateWidget(
          icon: Icons.search_off,
          message: 'No Results Found',
          secondaryMessage: 'We couldn\'t find any topics matching "${_searchController.text}"',
          actionText: 'Clear Search',
          onActionPressed: () {
            _searchController.clear();
            setState(() {
              _isSearching = false;
            });
          },
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.only(top: 12, bottom: 24),
      itemCount: topics.length,
      itemBuilder: (context, index) {
        final topic = topics[index];
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: DiscussionTopicCard(
            topic: topic,
            onTap: () => _navigateToDiscussionScreen(topic),
            onJoinTap: () => _handleJoinTopic(topic),
          ),
        ).animate().fadeIn(duration: 300.ms, delay: 30.ms * index);
      },
    );
  }

  void _navigateToDiscussionScreen(DiscussionTopic topic) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DiscussionScreen(topic: topic),
      ),
    );
  }
  
  Future<void> _handleJoinTopic(DiscussionTopic topic) async {
    final provider = Provider.of<EchoChambersProvider>(context, listen: false);
    
    if (topic.isJoined) {
      await provider.leaveTopic(topic.id);
    } else {
      await provider.joinTopic(topic.id);
    }
  }
}

class DiscussionTopicCard extends StatelessWidget {
  final DiscussionTopic topic;
  final VoidCallback onTap;
  final VoidCallback onJoinTap;

  const DiscussionTopicCard({
    super.key,
    required this.topic,
    required this.onTap,
    required this.onJoinTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Topic image and gradient overlay
            Stack(
              children: [
                // Image with smooth loading
                SizedBox(
                  height: 160,
                  width: double.infinity,
                  child: Image.network(
                    topic.imageUrl,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: topic.backgroundGradient,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: Colors.white.withOpacity(0.8),
                            value: loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded / 
                                  loadingProgress.expectedTotalBytes!
                                : null,
                          ),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: topic.backgroundGradient,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.image_not_supported_outlined,
                            color: Colors.white.withOpacity(0.6),
                            size: 32,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                // Gradient overlay
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.black.withOpacity(0.8),
                          Colors.transparent,
                          Colors.black.withOpacity(0.4),
                        ],
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        stops: const [0.0, 0.5, 1.0],
                      ),
                    ),
                  ),
                ),
                // Topic title and stats
                Positioned(
                  bottom: 12,
                  left: 12,
                  right: 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              '#${topic.title}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                shadows: [
                                  Shadow(
                                    color: Colors.black54,
                                    blurRadius: 3,
                                    offset: Offset(0, 1),
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (topic.isOfficial)
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.blue.withOpacity(0.7),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.verified,
                                      color: Colors.white,
                                      size: 12,
                                    ),
                                    SizedBox(width: 3),
                                    Text(
                                      'Official',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          const Spacer(),
                          _buildStatChip(
                            icon: Icons.forum_outlined,
                            label: '${topic.postsCount}',
                          ),
                          const SizedBox(width: 8),
                          _buildStatChip(
                            icon: Icons.people_outline,
                            label: '${topic.participantsCount}',
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        topic.description,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 14,
                          shadows: const [
                            Shadow(
                              color: Colors.black38,
                              blurRadius: 2,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                // Join button
                Positioned(
                  top: 12,
                  right: 12,
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(18),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onJoinTap,
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: topic.isJoined
                              ? Colors.green.withOpacity(0.8)
                              : Colors.black.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.3),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 3,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                topic.isJoined ? Icons.check : Icons.add,
                                color: Colors.white,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                topic.isJoined ? 'Joined' : 'Join',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // Hashtags section
            Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: topic.tags.map((tag) {
                  return GestureDetector(
                    onTap: () {
                      // Find topics with this tag and show them
                      final provider = Provider.of<EchoChambersProvider>(context, listen: false);
                      final taggedTopics = provider.topics.where((t) => 
                        t.tags.contains(tag)).toList();
                      
                      if (taggedTopics.isNotEmpty) {
                        showModalBottomSheet(
                          context: context,
                          backgroundColor: Colors.transparent,
                          isScrollControlled: true,
                          builder: (context) => DraggableScrollableSheet(
                            initialChildSize: 0.8,
                            minChildSize: 0.5,
                            maxChildSize: 0.95,
                            builder: (context, scrollController) => Container(
                              decoration: BoxDecoration(
                                color: theme.cardColor,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(20),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(top: 8),
                                    width: 40,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: theme.dividerColor,
                                      borderRadius: BorderRadius.circular(2.5),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: theme.colorScheme.primary.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(16),
                                          ),
                                          child: Text(
                                            '#$tag',
                                            style: TextStyle(
                                              color: theme.colorScheme.primary,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Topics',
                                          style: theme.textTheme.titleLarge,
                                        ),
                                        const Spacer(),
                                        IconButton(
                                          icon: const Icon(Icons.close),
                                          onPressed: () => Navigator.pop(context),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Divider(height: 1),
                                  Expanded(
                                    child: ListView.builder(
                                      controller: scrollController,
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      itemCount: taggedTopics.length,
                                      itemBuilder: (context, index) {
                                        return Padding(
                                          padding: const EdgeInsets.only(bottom: 16),
                                          child: DiscussionTopicCard(
                                            topic: taggedTopics[index],
                                            onTap: () {
                                              Navigator.pop(context);
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (context) => DiscussionScreen(
                                                    topic: taggedTopics[index],
                                                  ),
                                                ),
                                              );
                                            },
                                            onJoinTap: () {
                                              final provider = Provider.of<EchoChambersProvider>(
                                                context, 
                                                listen: false,
                                              );
                                              if (taggedTopics[index].isJoined) {
                                                provider.leaveTopic(taggedTopics[index].id);
                                              } else {
                                                provider.joinTopic(taggedTopics[index].id);
                                              }
                                            },
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: theme.colorScheme.primary.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        '#$tag',
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w500,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatChip({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: Colors.white,
            size: 14,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // App Bar shimmer
            Shimmer.fromColors(
              baseColor: theme.cardColor.withOpacity(0.9),
              highlightColor: theme.cardColor.withOpacity(0.6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Container(
                      width: 160,
                      height: 24,
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            // Search bar shimmer
            Shimmer.fromColors(
              baseColor: theme.cardColor.withOpacity(0.9),
              highlightColor: theme.cardColor.withOpacity(0.6),
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                height: 48,
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: theme.dividerColor.withOpacity(0.2)),
                ),
              ),
            ),
            
            // Hashtags shimmer
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 8),
              child: Shimmer.fromColors(
                baseColor: theme.cardColor.withOpacity(0.9),
                highlightColor: theme.cardColor.withOpacity(0.6),
                child: Container(
                  width: 150,
                  height: 20,
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            
            SizedBox(
              height: 46,
              child: Shimmer.fromColors(
                baseColor: theme.cardColor.withOpacity(0.9),
                highlightColor: theme.cardColor.withOpacity(0.6),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: 5,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Container(
                        width: 80,
                        height: 32,
                        decoration: BoxDecoration(
                          color: theme.cardColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: theme.dividerColor.withOpacity(0.5),
                            width: 1,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            
            const SizedBox(height: 8),
            const Divider(height: 1),
            
            // Topic cards shimmer
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                itemCount: 4,
                itemBuilder: (context, index) {
                  return Shimmer.fromColors(
                    baseColor: theme.cardColor.withOpacity(0.9),
                    highlightColor: theme.cardColor.withOpacity(0.6),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Container(
                        height: 240,
                        decoration: BoxDecoration(
                          color: theme.cardColor,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.08),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Container(
                              height: 160,
                              width: double.infinity,
                              color: theme.cardColor,
                            ),
                            const SizedBox(height: 12),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Row(
                                children: [
                                  Container(
                                    width: 120,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color: theme.cardColor,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                  const Spacer(),
                                  Container(
                                    width: 40,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color: theme.cardColor,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Row(
                                children: List.generate(
                                  3,
                                  (i) => Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: Container(
                                      width: 60,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: theme.cardColor,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorScreen extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const _ErrorScreen({
    required this.error,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.error_outline_rounded,
                    size: 40,
                    color: theme.colorScheme.error,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Error Loading Discussions',
                  style: theme.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  error,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.textTheme.bodyLarge?.color?.withOpacity(0.7),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                ElevatedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DiscussionScreen extends StatefulWidget {
  final DiscussionTopic topic;

  const DiscussionScreen({
    super.key,
    required this.topic,
  });

  @override
  State<DiscussionScreen> createState() => _DiscussionScreenState();
}

class _DiscussionScreenState extends State<DiscussionScreen> {
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';
  List<Post> _posts = [];
  final TextEditingController _newPostController = TextEditingController();
  
  @override
  void initState() {
    super.initState();
    _loadPosts();
  }
  
  @override
  void dispose() {
    _newPostController.dispose();
    super.dispose();
  }
  
  Future<void> _loadPosts() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    
    try {
      final provider = Provider.of<EchoChambersProvider>(context, listen: false);
      final posts = await provider.fetchPostsForTopic(widget.topic.id);
      
      setState(() {
        _posts = posts;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _hasError = true;
        _errorMessage = 'Failed to load posts. Please try again.';
        _isLoading = false;
      });
    }
  }
  
  Future<void> _addPost() async {
    final content = _newPostController.text.trim();
    if (content.isEmpty) return;
    
    setState(() {
      _isLoading = true;
    });
    
    try {
      final provider = Provider.of<EchoChambersProvider>(context, listen: false);
      final newPost = await provider.addPost(widget.topic.id, content);
      
      if (newPost != null) {
        _newPostController.clear();
        await _loadPosts(); // Reload all posts
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to add post')),
        );
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200.0,
            pinned: true,
            backgroundColor: Colors.black,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.of(context).pop(),
            ),
            actions: [
              Consumer<EchoChambersProvider>(
                builder: (context, provider, _) {
                  final isJoined = provider.joinedTopics.any(
                    (t) => t.id == widget.topic.id
                  );
                  
                  return TextButton.icon(
                    icon: Icon(
                      isJoined ? Icons.check : Icons.add,
                      color: Colors.white,
                    ),
                    label: Text(
                      isJoined ? 'Joined' : 'Join',
                      style: const TextStyle(color: Colors.white),
                    ),
                    onPressed: () {
                      if (isJoined) {
                        provider.leaveTopic(widget.topic.id);
                      } else {
                        provider.joinTopic(widget.topic.id);
                      }
                    },
                  );
                },
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '#${widget.topic.title}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (widget.topic.isOfficial)
                    const Padding(
                      padding: EdgeInsets.only(left: 4),
                      child: Icon(
                        Icons.verified,
                        color: Colors.blue,
                        size: 16,
                      ),
                    ),
                ],
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    widget.topic.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: widget.topic.backgroundGradient,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                      );
                    },
                  ),
                  // Dark gradient overlay
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withOpacity(0.3),
                          Colors.black.withOpacity(0.8),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isLoading)
            const SliverFillRemaining(
              child: Center(
                child: CircularProgressIndicator(),
              ),
            )
          else if (_hasError)
            SliverFillRemaining(
              child: NetworkErrorWidget(
                onRetry: _loadPosts,
                message: _errorMessage,
                title: 'Failed to Load Posts',
              ),
            )
          else if (_posts.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: EmptyStateWidget(
                  icon: Icons.forum_outlined,
                  message: 'No Posts Yet',
                  secondaryMessage: 'Be the first to start a discussion on this topic!',
                  actionText: 'Refresh',
                  onActionPressed: _loadPosts,
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final post = _posts[index];
                  return PostCard(post: post);
                },
                childCount: _posts.length,
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 8,
            right: 8,
            top: 8,
          ),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 5,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _newPostController,
                  decoration: const InputDecoration(
                    hintText: 'Add your thoughts...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(25)),
                    ),
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.send),
                onPressed: _addPost,
                color: Theme.of(context).colorScheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PostCard extends StatelessWidget {
  final Post post;

  const PostCard({super.key, required this.post});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.8),
              border: Border.all(color: Colors.grey.withOpacity(0.2)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundImage: post.author.profilePicUrl != null && post.author.profilePicUrl!.isNotEmpty
                          ? NetworkImage(post.author.profilePicUrl!)
                          : null,
                      backgroundColor: Colors.grey[300],
                      child: post.author.profilePicUrl == null || post.author.profilePicUrl!.isEmpty
                          ? Text(post.author.username.isNotEmpty ? post.author.username.substring(0, 1) : '?')
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            post.author.username,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            _getTimeString(post.createdAt),
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Options menu for author's own posts
                    if (post.author.id == _getCurrentUserId(context))
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert),
                        onSelected: (value) {
                          if (value == 'delete') {
                            _confirmDeletePost(context, post);
                          } else if (value == 'edit') {
                            _showEditDialog(context, post);
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit, size: 20),
                                SizedBox(width: 8),
                                Text('Edit'),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete, size: 20, color: Colors.red),
                                SizedBox(width: 8),
                                Text('Delete', style: TextStyle(color: Colors.red)),
                              ],
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  post.content,
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        _ActionButton(
                          icon: _isPostLikedByCurrentUser(context, post) ? Icons.thumb_up : Icons.thumb_up_outlined,
                          text: post.likesCount.toString(),
                          color: _isPostLikedByCurrentUser(context, post) ? Colors.blue : Colors.grey,
                          onTap: () => _handleLike(context, post),
                        ),
                        const SizedBox(width: 16),
                        _ActionButton(
                          icon: _isPostDislikedByCurrentUser(context, post) ? Icons.thumb_down : Icons.thumb_down_outlined,
                          text: '${post.dislikesCount ?? 0}',
                          color: _isPostDislikedByCurrentUser(context, post) ? Colors.red : Colors.grey,
                          onTap: () => _handleDislike(context, post),
                        ),
                        const SizedBox(width: 16),
                        _ActionButton(
                          icon: Icons.comment_outlined,
                          text: post.repliesCount.toString(),
                          onTap: () => _showComments(context, post),
                        ),
                      ],
                    ),
                    _ActionButton(
                      icon: Icons.share_outlined,
                      text: 'Share',
                      onTap: () => _sharePost(context, post),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getTimeString(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()}y';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()}mo';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m';
    } else {
      return 'now';
    }
  }

  // Helper to get current user ID
  String _getCurrentUserId(BuildContext context) {
    // For now, use the first mock user as the current user
    return User.getMockUsers()[0].id;
  }

  // Helper to check if post is liked by current user
  bool _isPostLikedByCurrentUser(BuildContext context, Post post) {
    final currentUserId = _getCurrentUserId(context);
    // Check if post has reactions and if current user has liked it
    if (post.reactions == null) return false;
    return post.reactions!.any((reaction) => 
      reaction.user.id == currentUserId && reaction.type == 'like');
  }

  // Helper to check if post is disliked by current user
  bool _isPostDislikedByCurrentUser(BuildContext context, Post post) {
    final currentUserId = _getCurrentUserId(context);
    // Check if post has reactions and if current user has disliked it
    if (post.reactions == null) return false;
    return post.reactions!.any((reaction) => 
      reaction.user.id == currentUserId && reaction.type == 'dislike');
  }

  void _confirmDeletePost(BuildContext context, Post post) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Post'),
        content: const Text('Are you sure you want to delete this post? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _deletePost(context, post);
            },
            child: const Text('DELETE', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _deletePost(BuildContext context, Post post) async {
    try {
      final provider = Provider.of<EchoChambersProvider>(context, listen: false);
      final service = Provider.of<EchoChambersService>(context, listen: false);
      
      // Call the service to delete the post
      await service.deletePost(post.topicId ?? '', post.id);
      
      // Refresh posts in the provider
      if (post.topicId != null) {
        provider.refreshPostsForTopic(post.topicId!);
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Post deleted successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete post: $e')),
      );
    }
  }

  void _showEditDialog(BuildContext context, Post post) {
    final controller = TextEditingController(text: post.content);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Post'),
        content: TextField(
          controller: controller,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'Edit your post...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _updatePost(context, post, controller.text.trim());
            },
            child: const Text('SAVE'),
          ),
        ],
      ),
    );
  }

  void _updatePost(BuildContext context, Post post, String newContent) async {
    if (newContent.isEmpty || newContent == post.content) return;
    
    try {
      final provider = Provider.of<EchoChambersProvider>(context, listen: false);
      final service = Provider.of<EchoChambersService>(context, listen: false);
      
      // Call the service to update the post
      await service.updatePost(post.topicId ?? '', post.id, newContent);
      
      // Refresh posts in the provider
      if (post.topicId != null) {
        provider.refreshPostsForTopic(post.topicId!);
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Post updated successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update post: $e')),
      );
    }
  }

  void _handleLike(BuildContext context, Post post) async {
    try {
      final provider = Provider.of<EchoChambersProvider>(context, listen: false);
      final service = Provider.of<EchoChambersService>(context, listen: false);
      final isLiked = _isPostLikedByCurrentUser(context, post);
      final isDisliked = _isPostDislikedByCurrentUser(context, post);
      
      if (isLiked) {
        // If already liked, unlike
        await service.unlikePost(post.topicId ?? '', post.id);
      } else {
        // If liked while previously disliked, remove dislike first
        if (isDisliked) {
          await service.undislikePost(post.topicId ?? '', post.id);
        }
        await service.likePost(post.topicId ?? '', post.id);
      }
      
      // Refresh posts in the provider
      if (post.topicId != null) {
        provider.refreshPostsForTopic(post.topicId!);
      }
    } catch (e) {
      final isLiked = _isPostLikedByCurrentUser(context, post);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to ${isLiked ? 'unlike' : 'like'} post: $e')),
      );
    }
  }

  void _handleDislike(BuildContext context, Post post) async {
    try {
      final provider = Provider.of<EchoChambersProvider>(context, listen: false);
      final service = Provider.of<EchoChambersService>(context, listen: false);
      final isDisliked = _isPostDislikedByCurrentUser(context, post);
      final isLiked = _isPostLikedByCurrentUser(context, post);
      
      if (isDisliked) {
        // If already disliked, remove dislike
        await service.undislikePost(post.topicId ?? '', post.id);
      } else {
        // If disliked while previously liked, remove like first
        if (isLiked) {
          await service.unlikePost(post.topicId ?? '', post.id);
        }
        await service.dislikePost(post.topicId ?? '', post.id);
      }
      
      // Refresh posts in the provider
      if (post.topicId != null) {
        provider.refreshPostsForTopic(post.topicId!);
      }
    } catch (e) {
      final isDisliked = _isPostDislikedByCurrentUser(context, post);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to ${isDisliked ? 'remove dislike' : 'dislike'} post: $e')),
      );
    }
  }

  void _showComments(BuildContext context, Post post) {
    // Navigate to comments screen or show comments in a bottom sheet
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 8),
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Comments',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: 10, // Replace with actual comments count
                  itemBuilder: (context, index) {
                    // Replace with actual comment data
                    return ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.person),
                      ),
                      title: Text('User ${index + 1}'),
                      subtitle: Text('This is comment ${index + 1}'),
                      trailing: Text('${index}m ago'),
                    );
                  },
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).viewInsets.bottom,
                    left: 8,
                    right: 8,
                    top: 8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          decoration: const InputDecoration(
                            hintText: 'Add a comment...',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(Radius.circular(25)),
                            ),
                            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.send),
                        onPressed: () {},
                        color: Theme.of(context).primaryColor,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _sharePost(BuildContext context, Post post) {
    // Implement sharing functionality
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sharing functionality not implemented yet')),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.text,
    this.color = Colors.grey,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 4),
            Text(
              text,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyStateWidget extends StatelessWidget {
  final String message;
  final String? secondaryMessage;
  final IconData icon;
  final VoidCallback? onActionPressed;
  final String? actionText;

  const EmptyStateWidget({
    super.key,
    required this.message,
    this.secondaryMessage,
    this.icon = Icons.search_off_rounded,
    this.onActionPressed,
    this.actionText,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 40,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.textTheme.bodyLarge?.color?.withOpacity(0.7),
              ),
            ),
            if (secondaryMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                secondaryMessage!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.textTheme.bodyLarge?.color?.withOpacity(0.5),
                ),
              ),
            ],
            if (onActionPressed != null && actionText != null) ...[
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: onActionPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: Text(actionText!),
              ),
            ],
          ],
        ),
      ),
    );
  }
} 