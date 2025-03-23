import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/SubscriptionProvider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/models/spectator.dart';
import 'package:pov/widgets/bottomsheets/creator_price_bottomsheet.dart';
import 'package:pov/widgets/subscribers/ShimmerSubscriberTile.dart';
import 'package:pov/themes/app_fonts.dart';
import 'dart:async';
import 'dart:ui';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/rendering.dart';

class ManageSubscriptionsScreen extends StatefulWidget {
  const ManageSubscriptionsScreen({super.key});

  @override
  State<ManageSubscriptionsScreen> createState() =>
      _ManageSubscriptionsScreenState();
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
  late KeyboardVisibilityController _keyboardVisibilityController;
  final FocusNode _searchFocusNode = FocusNode();
  bool _isKeyboardVisible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSubscribers();
    });
    _scrollController.addListener(_onScroll);
    _keyboardVisibilityController = KeyboardVisibilityController();
    _keyboardVisibilityController.onChange.listen((bool visible) {
      if (mounted) {
        setState(() {
          _isKeyboardVisible = visible;
        });
      }
    });
    _searchFocusNode.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _debounceTimer?.cancel();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels ==
        _scrollController.position.maxScrollExtent) {
      if (!_isLoading && _hasMore) {
        _loadSubscribers(page: _currentPage + 1);
      }
    }
  }

  Future<void> _loadSubscribers({int page = 1}) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _error = null;
      if (page == 1) {
        _subscribers = [];
        _hasMore = true;
      }
    });

    try {
      final subscriptionProvider =
          Provider.of<SubscriptionProvider>(context, listen: false);
      final result = await subscriptionProvider.getSubscribers(
        page: page,
        searchQuery: _searchQuery,
      );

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
      }
    } catch (e) {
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

    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 500), () {
      if (mounted) {
        _loadSubscribers(page: 1);
      }
    });
  }

  void _applyFilters() {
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
      useSafeArea: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: CreatorPriceBottomSheet(
          onPriceUpdated: (newPrice) {
            final profileProvider =
                Provider.of<ProfileProvider>(context, listen: false);
            final updatedCreator = profileProvider.creator?.copyWith(
              subscriptionPrice: newPrice,
            );
            if (updatedCreator != null) {
              profileProvider.updateCreatorLocally(updatedCreator);
            }
          },
        ),
      ),
    );
  }

  Widget _buildSubscriberTile(Spectator subscriber) {
    final theme = Theme.of(context);
    final isPremium = subscriber.isPremium;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16.r),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {}, // Optional: Handle tap on subscriber
            child: Padding(
              padding: EdgeInsets.all(16.w),
              child: Row(
                children: [
                  // Profile Picture
                  Container(
                    width: 50.w,
                    height: 50.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: theme.colorScheme.shadow.withOpacity(0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: CircleAvatar(
                      backgroundImage: NetworkImage(subscriber.user?.profilePicUrl ?? ''),
                      backgroundColor: theme.colorScheme.surfaceVariant,
                    ),
                  ),
                  SizedBox(width: 16.w),
                  // User Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          subscriber.user?.username ?? 'Unknown User',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontFamily: 'GilroyBold',
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                          decoration: BoxDecoration(
                            color: isPremium 
                                ? theme.colorScheme.primary.withOpacity(0.1)
                                : theme.colorScheme.surfaceVariant,
                            borderRadius: BorderRadius.circular(6.r),
                          ),
                          child: Text(
                            isPremium ? 'Premium' : 'Free',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: isPremium 
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'GilroyMedium',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Block Button
                  TextButton(
                    onPressed: () => _showBlockDialog(subscriber),
                    style: TextButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                    ),
                    child: Text(
                      'Block',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.error,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'GilroyMedium',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showBlockDialog(Spectator subscriber) async {
    final theme = Theme.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        title: Text(
          'Block Subscriber',
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.bold,
            fontFamily: 'GilroyBold',
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to block ${subscriber.user?.username}?',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface,
                fontFamily: 'GilroyRegular',
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              'This will also unsubscribe them from your content.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.7),
                fontFamily: 'GilroyRegular',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
                fontFamily: 'GilroyMedium',
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            child: Text(
              'Block',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onError,
                fontWeight: FontWeight.w600,
                fontFamily: 'GilroyMedium',
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final subscriptionProvider = Provider.of<SubscriptionProvider>(context, listen: false);
      final profileProvider = Provider.of<ProfileProvider>(context, listen: false);

      await subscriptionProvider.unsubscribe(subscriber.pk);
      final success = await profileProvider.blockUser(subscriber.pk);

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${subscriber.user?.username} has been blocked',
                style: TextStyle(
                  fontFamily: 'GilroyMedium',
                  fontSize: 14.sp,
                ),
              ),
              backgroundColor: theme.colorScheme.primary,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
          );
          _loadSubscribers(page: 1);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Failed to block user'),
              backgroundColor: theme.colorScheme.error,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
          );
        }
      }
    }
  }

  Widget _buildContent() {
    final theme = Theme.of(context);

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Error loading subscribers',
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.onSurface,
                fontFamily: AppFonts.gilroyBold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.7),
                fontFamily: AppFonts.gilroyRegular,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => _loadSubscribers(page: 1),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: Text(
                'Retry',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onPrimary,
                  fontWeight: FontWeight.bold,
                  fontFamily: AppFonts.gilroyBold,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_isLoading && _subscribers.isEmpty) {
      return ListView.builder(
        itemCount: 5,
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemBuilder: (context, index) => const ShimmerSubscriberTile(),
      );
    }

    if (_subscribers.isEmpty && !_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline,
              size: 64,
              color: theme.colorScheme.onSurface.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isEmpty
                  ? 'No subscribers yet'
                  : 'No subscribers found for "$_searchQuery"',
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.onSurface,
                fontFamily: AppFonts.gilroyBold,
              ),
              textAlign: TextAlign.center,
            ),
            if (_searchQuery.isEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Share your content to get more subscribers',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.7),
                  fontFamily: AppFonts.gilroyRegular,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadSubscribers(page: 1),
      color: theme.colorScheme.primary,
      backgroundColor: theme.colorScheme.surface,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: _subscribers.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _subscribers.length) {
            return const ShimmerSubscriberTile();
          }
          return _buildSubscriberTile(_subscribers[index]);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final creator = context.watch<ProfileProvider>().creator;
    final totalSubscribers = creator?.subscribers ?? 0;
    final subscriptionPrice = creator?.subscriptionPrice ?? 0.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Manage Subscriptions',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
            fontFamily: 'GilroyBold',
          ),
        ),
        centerTitle: false,
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
      ),
      body: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Subscribers',
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'GilroyBold',
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    'Total: $totalSubscribers',
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: Colors.grey[600],
                      fontFamily: 'GilroyMedium',
                    ),
                  ),
                  SizedBox(height: 16.h),
                  GestureDetector(
                    onTap: () {
                      // This prevents taps from dismissing the keyboard when tapping on the area around the text field
                    },
                    behavior: HitTestBehavior.translucent,
                    child: Container(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(25.r),
                        boxShadow: [
                          BoxShadow(
                            color: theme.colorScheme.shadow.withOpacity(0.08),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                        border: Border.all(
                          color: _searchFocusNode.hasFocus 
                              ? theme.colorScheme.primary.withOpacity(0.3) 
                              : theme.colorScheme.onSurface.withOpacity(0.1),
                          width: 1.5,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(25.r),
                        child: BackdropFilter(
                          filter: _searchFocusNode.hasFocus 
                              ? ImageFilter.blur(sigmaX: 8, sigmaY: 8) 
                              : ImageFilter.blur(sigmaX: 0, sigmaY: 0),
                          child: TextField(
                            controller: _searchController,
                            focusNode: _searchFocusNode,
                            onChanged: (value) {
                              setState(() {
                                _searchQuery = value.trim();
                              });
                              _onSearchChanged(_searchQuery);
                            },
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontFamily: 'GilroyMedium',
                              color: theme.colorScheme.onSurface,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Search subscribers',
                              hintStyle: TextStyle(
                                fontSize: 16.sp,
                                fontFamily: 'GilroyMedium',
                                color: theme.colorScheme.onSurface.withOpacity(0.5),
                              ),
                              prefixIcon: Icon(
                                Icons.search,
                                color: _searchFocusNode.hasFocus 
                                    ? theme.colorScheme.primary 
                                    : theme.colorScheme.onSurface.withOpacity(0.5),
                                size: 20.sp,
                              ),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: Icon(
                                        Icons.clear,
                                        color: theme.colorScheme.onSurface.withOpacity(0.5),
                                        size: 20.sp,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _searchController.clear();
                                          _searchQuery = '';
                                        });
                                        _onSearchChanged('');
                                        // Hide keyboard when clearing search
                                        if (_isKeyboardVisible) {
                                          FocusScope.of(context).unfocus();
                                        }
                                      },
                                    )
                                  : null,
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 16.w),
                              fillColor: _searchFocusNode.hasFocus 
                                  ? theme.colorScheme.primary.withOpacity(0.05) 
                                  : theme.colorScheme.surface,
                              filled: true,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h),
                ],
              ),
            ),
          ),
          Expanded(
            child: _buildContent(),
          ),
          Container(
            padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 48.0, top: 16.0),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.onSurface.withOpacity(0.05),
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
                    Text(
                      'Your Monthly Premium Subscription Cost:',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                        fontFamily: AppFonts.gilroyMedium,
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
                          '${(subscriptionPrice * 10).toInt()}',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                            fontFamily: AppFonts.gilroyBold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                IconButton(
                  onPressed: _showPriceBottomSheet,
                  icon: Icon(
                    Icons.edit,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
