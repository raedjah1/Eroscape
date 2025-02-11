import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/SubscriptionProvider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/models/spectator.dart';
import 'package:pov/widgets/bottomsheets/creator_price_bottomsheet.dart';
import 'package:pov/widgets/subscribers/ShimmerSubscriberTile.dart';
import 'dart:async';

class ManageSubscriptionsScreen extends StatefulWidget {
  const ManageSubscriptionsScreen({super.key});

  @override
  State<ManageSubscriptionsScreen> createState() => _ManageSubscriptionsScreenState();
}

class _ManageSubscriptionsScreenState extends State<ManageSubscriptionsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<Spectator> _subscribers = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _currentPage = 1;
  String _searchQuery = '';
  bool _isSearching = false;
  String? _error;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    // Use addPostFrameCallback to load data after the build is complete
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSubscribers();
    });
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels == _scrollController.position.maxScrollExtent) {
      if (!_isLoading && _hasMore) {
        _loadSubscribers(page: _currentPage + 1);
      }
    }
  }

  Future<void> _loadSubscribers({int page = 1}) async {
    if (_isLoading) return;

    print('Starting to load subscribers - Page: $page, Query: $_searchQuery');
    
    setState(() {
      _isLoading = true;
      _error = null;
      if (page == 1) {
        _subscribers = [];
        _hasMore = true;
      }
    });

    try {
      print('Fetching subscribers from provider...');
      final subscriptionProvider = Provider.of<SubscriptionProvider>(context, listen: false);
      final result = await subscriptionProvider.getSubscribers(
        page: page,
        searchQuery: _searchQuery,
      );

      print('Received subscriber result:');
      print('Number of subscribers: ${result.subscribers.length}');
      print('Has more: ${result.hasMore}');

      if (mounted) {
        setState(() {
          if (page == 1) {
            _subscribers = result.subscribers;
          } else {
            _subscribers.addAll(result.subscribers);
          }
          _hasMore = result.hasMore;
          _currentPage = page;
          _error = null;
        });
        print('Updated state - Total subscribers: ${_subscribers.length}');
      }
    } catch (e, stackTrace) {
      print('Error loading subscribers: $e');
      print('Stack trace: $stackTrace');
      if (mounted) {
        setState(() {
          _error = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _onSearchChanged(String query) {
    if (_searchController.text != query) return;
    
    setState(() {
      _searchQuery = query;
      _currentPage = 1;
      _hasMore = true;
    });
    
    // Cancel previous debounce timer
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 500), () {
      if (mounted) {
        _loadSubscribers(page: 1);
      }
    });
  }

  void _showPriceBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CreatorPriceBottomSheet(
        onPriceUpdated: (newPrice) {
          // Update the creator's subscription price locally
          final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
          final updatedCreator = profileProvider.creator?.copyWith(
            subscriptionPrice: newPrice,
          );
          if (updatedCreator != null) {
            profileProvider.updateCreatorLocally(updatedCreator);
          }
        },
      ),
    );
  }

  Widget _buildSubscriberTile(Spectator subscriber) {
    return ListTile(
      leading: CircleAvatar(
        backgroundImage: NetworkImage(subscriber.user?.profilePicUrl ?? ''),
        radius: 25,
      ),
      title: Text(
        subscriber.user?.username ?? 'Unknown User',
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
      subtitle: Text(
        subscriber.isPremium ? 'Premium' : 'Free',
        style: TextStyle(
          color: subscriber.isPremium ? Colors.green : Colors.grey,
        ),
      ),
      trailing: TextButton(
        onPressed: () async {
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Block Subscriber'),
              content: Text('Are you sure you want to block ${subscriber.user?.username}? This will also unsubscribe them from your content.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                  child: const Text('Block'),
                ),
              ],
            ),
          );

          if (confirmed == true && mounted) {
            final subscriptionProvider = Provider.of<SubscriptionProvider>(context, listen: false);
            final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
            
            // First unsubscribe them
            await subscriptionProvider.unsubscribe(subscriber.pk);
            
            // Then block them
            final success = await profileProvider.blockUser(subscriber.pk);
            
            if (mounted) {
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('User has been blocked'),
                    backgroundColor: Colors.green,
                  ),
                );
                // Refresh the subscribers list
                _loadSubscribers(page: 1);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Failed to block user'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            }
          }
        },
        child: const Text(
          'Block',
          style: TextStyle(color: Colors.red),
        ),
      ),
    );
  }

  Widget _buildContent() {
    print('Building content - Loading: $_isLoading, Error: $_error, Subscribers count: ${_subscribers.length}');
    
    if (_error != null) {
      print('Showing error state: $_error');
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Error loading subscribers: $_error',
              style: TextStyle(color: Colors.red),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () => _loadSubscribers(page: 1),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_isLoading && _subscribers.isEmpty) {
      print('Showing loading state');
      return ListView.builder(
        itemCount: 5,
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemBuilder: (context, index) => const ShimmerSubscriberTile(),
      );
    }

    if (_subscribers.isEmpty && !_isLoading) {
      print('Showing empty state');
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline,
              size: 48,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isEmpty
                  ? 'No subscribers yet'
                  : 'No subscribers found for "$_searchQuery"',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    print('Building subscriber list with ${_subscribers.length} items');
    return RefreshIndicator(
      onRefresh: () => _loadSubscribers(page: 1),
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: _subscribers.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _subscribers.length) {
            return const ShimmerSubscriberTile();
          }
          final subscriber = _subscribers[index];
          print('Building tile for subscriber ${subscriber.user?.username ?? 'Unknown'} at index $index');
          return _buildSubscriberTile(subscriber);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final creator = context.watch<ProfileProvider>().creator;
    final totalSubscribers = creator?.subscribers ?? 0;
    final subscriptionPrice = creator?.subscriptionPrice ?? 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Subscriptions'),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search Subscribers',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'My Subscribers',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  '$totalSubscribers total subscribers',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _buildContent(),
          ),
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Monthly Subscription Credits:',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                    Row(
                      children: [
                        SvgPicture.asset(
                          'assets/icons/pov_coin.svg',
                          width: 24,
                          height: 24,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${(subscriptionPrice * 100).toInt()}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                IconButton(
                  onPressed: _showPriceBottomSheet,
                  icon: const Icon(Icons.edit),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
} 