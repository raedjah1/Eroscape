import 'package:flutter/material.dart';
import 'package:preload_page_view/preload_page_view.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/screens/spectator_screens/watch_single_vision_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lottie/lottie.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import 'package:pov/providers/VisionProvider.dart';

class WatchVisionScreen extends StatefulWidget {
  final List<Vision> visions;
  final int initialIndex;
  final bool enableChat;
  final bool showControls;
  final bool isActive;
  final String? authToken;
  final bool enableRecommendations;
  final bool isTesting;
  final bool isTrending;
  final bool isRecommended;

  WatchVisionScreen({
    Key? key,
    required List<Vision> visions,
    this.initialIndex = 0,
    this.enableChat = true,
    this.showControls = true,
    this.isActive = true,
    this.authToken,
    this.enableRecommendations = false,
    this.isTesting = false,
    this.isTrending = false,
    this.isRecommended = false,
  }) : visions = List<Vision>.from(visions), super(key: key);

  @override
  _WatchVisionScreenState createState() => _WatchVisionScreenState();
}

class _WatchVisionScreenState extends State<WatchVisionScreen> {
  late PreloadPageController _pageController;
  int _currentIndex = 0;
  bool _isChangingPage = false;
  Timer? _pageChangeTimer;
  Timer? _swipeOverlayTimer;
  bool _showSwipeOverlay = false;
  final Map<int, GlobalKey<WatchSingleVisionPageState>> _pageKeys = {};
  bool _isLoadingMore = false;
  int _currentPage = 1;

  // NEW: fullscreen state variable maintained in parent.
  bool _isFullscreen = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PreloadPageController(
      initialPage: widget.initialIndex,
    );
    
    // Initialize keys for initial and adjacent pages
    _initializeKeysAroundIndex(widget.initialIndex);
    
    // Check if it's first time and show overlay
    _checkFirstTimeUser();
    
    // Initialize current page counter based on provider's data
    if (widget.isTrending || widget.isRecommended) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _initializeCurrentPage();
      });
    }
  }

  Future<void> _checkFirstTimeUser() async {
    final prefs = await SharedPreferences.getInstance();
    final hasSeenSwipeOverlay = prefs.getBool('has_seen_vision_swipe') ?? false;
    
    if (!hasSeenSwipeOverlay && mounted) {
      _swipeOverlayTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) {
          setState(() {
            _showSwipeOverlay = true;
          });
          
          // Hide overlay after 4 seconds
          Timer(const Duration(seconds: 4), () {
            if (mounted) {
              setState(() {
                _showSwipeOverlay = false;
              });
              // Save that user has seen the overlay
              prefs.setBool('has_seen_vision_swipe', true);
            }
          });
        }
      });
    }
  }

  void _initializeKeysAroundIndex(int index) {
    // Clear far away keys to manage memory
    _pageKeys.removeWhere((pageIndex, _) => (pageIndex - index).abs() > 2);
    
    // Ensure keys exist for current and adjacent pages
    for (int i = -1; i <= 1; i++) {
      final pageIndex = index + i;
      if (pageIndex >= 0 && pageIndex < widget.visions.length) {
        _pageKeys.putIfAbsent(
          pageIndex,
          () => GlobalKey<WatchSingleVisionPageState>(),
        );
      }
    }
  }

  void _cleanupDistantPages(int currentIndex) {
    // Get indices that are too far from current index
    final distantIndices = _pageKeys.keys.where((index) => 
      (index - currentIndex).abs() > 2
    ).toList();

    // Cleanup distant pages
    for (final index in distantIndices) {
      _pageKeys[index]?.currentState?.dispose();
      _pageKeys.remove(index);
    }
  }

  @override
  void dispose() {
    _pageChangeTimer?.cancel();
    _swipeOverlayTimer?.cancel();
    _pageController.dispose();
    _pageKeys.clear();
    super.dispose();
  }

  void _handlePageChange(int index) {
    if (_isChangingPage) return;
    
    _pageChangeTimer?.cancel();
    
    setState(() {
      _isChangingPage = true;
      _currentIndex = index;
    });

    // Initialize keys for new position
    _initializeKeysAroundIndex(index);
    
    // Cleanup distant pages
    _cleanupDistantPages(index);

    // Check if we need to load more visions
    // If we're 3 items away from the end of the list
    if ((widget.isTrending || widget.isRecommended) && 
        index >= widget.visions.length - 3 && 
        !_isLoadingMore) {
      _loadMoreVisions();
    }

    _pageChangeTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() {
          _isChangingPage = false;
        });
      }
    });
  }

  void _initializeCurrentPage() {
    if (!mounted) return;
    
    final visionProvider = Provider.of<VisionProvider>(context, listen: false);
    int lastPageLoaded = 1;
    
    if (widget.isTrending) {
      // Find the highest page number in trending visions
      lastPageLoaded = visionProvider.getHighestTrendingPage();
    } else if (widget.isRecommended) {
      // Find the highest page number in recommended visions
      lastPageLoaded = visionProvider.getHighestRecommendedPage();
    }
    
    setState(() {
      _currentPage = lastPageLoaded;
    });
  }
  
  Future<void> _loadMoreVisions() async {
    if (_isLoadingMore || !mounted) return;
    
    setState(() {
      _isLoadingMore = true;
    });
    
    try {
      final visionProvider = Provider.of<VisionProvider>(context, listen: false);
      List<Vision> newVisions = [];
      
      if (widget.isTrending) {
        newVisions = await visionProvider.getTrendingVisions(page: _currentPage + 1);
      } else if (widget.isRecommended) {
        newVisions = await visionProvider.getRecommendedVisions(page: _currentPage + 1);
      }
      
      if (newVisions.isNotEmpty && mounted) {
        setState(() {
          // Add new visions to our list, avoiding duplicates
          for (var vision in newVisions) {
            if (!widget.visions.any((v) => v.pk == vision.pk)) {
              widget.visions.add(vision);
            }
          }
          _currentPage += 1;
        });
      }
    } catch (e) {
      print('Error loading more visions: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PreloadPageView.builder(
            scrollDirection: Axis.vertical,
            controller: _pageController,
            preloadPagesCount: 2,
            itemCount: widget.visions.length,
            onPageChanged: _handlePageChange,
            itemBuilder: (context, index) {
              final isActive = widget.isActive && 
                              index == _currentIndex && 
                              !_isChangingPage;
              
              // Create key if it doesn't exist
              if (!_pageKeys.containsKey(index)) {
                _pageKeys[index] = GlobalKey<WatchSingleVisionPageState>();
              }

              print('Vision: ${widget.visions[index].url}');

              return WatchSingleVisionPage(
                key: _pageKeys[index],
                vision: widget.visions[index],
                enableChat: widget.enableChat,
                showControls: widget.showControls,
                isActive: isActive,
                authToken: widget.authToken,
                // NEW: pass fullscreen state and a callback to update it.
                isFullscreen: _isFullscreen,
                onFullscreenChanged: (bool newVal) {
                  setState(() {
                    _isFullscreen = newVal;
                  });
                },
              );
            },
            physics: const BouncingScrollPhysics(),
          ),
          if (_showSwipeOverlay)
            IgnorePointer(
              child: Container(
                color: Colors.black.withOpacity(0.5),
                child: Center(
                  child: SizedBox(
                    height: 200,
                    width: 200,
                    child: Lottie.asset(
                      'assets/animations/swipeup.json',
                      fit: BoxFit.contain,
                      repeat: true,
                    ),
                  ),
                ),
              ),
            ),
          // Loading indicator when fetching more visions
          if (_isLoadingMore)
            Positioned(
              bottom: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
