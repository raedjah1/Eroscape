import 'package:flutter/material.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:provider/provider.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/widgets/creator/creator_vision_card.dart';
import 'package:pov/widgets/creator/creator_vision_grid_card.dart';
import 'package:pov/screens/creator/filter_sort_screen.dart';
import 'package:pov/widgets/creator/drafts_bottom_sheet.dart';
import 'package:shimmer/shimmer.dart';
import 'dart:async';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_debouncer/flutter_debouncer.dart';
import 'package:async/async.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/*
 * Improved implementation with:
 * 1. Proper request cancellation: Active requests are canceled when a new one starts
 * 2. Immediate UI feedback: Existing visions are cleared when a search/filter is initiated
 * 3. Shimmer loading for empty states: Shows loading feedback during searches with no results
 * 4. Better empty state handling: With pull-to-refresh support for empty results
 * 5. Using flutter_debouncer package for cleaner debounce implementation
 * 6. Using CancelableOperation for proper cancellation of in-flight network requests
 * 7. Added grid view option for a modern UI experience
 * 8. Improved emoji support across all text elements
 */

class CreatorMyPOVScreen extends StatefulWidget {
  final int creatorId;

  const CreatorMyPOVScreen({super.key, required this.creatorId});

  @override
  _CreatorMyPOVScreenState createState() => _CreatorMyPOVScreenState();
}

class _CreatorMyPOVScreenState extends State<CreatorMyPOVScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  List<String> _selectedHashtags = [];
  int _currentPage = 1;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _draftsOnly = false;
  String _sortBy = 'Newest';
  bool _isFiltered = false;
  bool _isLoading = false;
  String _searchQuery = '';
  final Debouncer _debouncer = Debouncer();
  bool _isDebouncing = false;
  int _activeRequestId = 0;
  CancelableOperation? _currentOperation;
  bool _hasMoreItems = true;
  late final VisionProvider _visionProvider;
  bool _visionProviderInitialized = false;
  
  // New property for view mode toggle
  bool _isGridView = false;

  // In the _CreatorPOVsScreenState class, add these variables
  late KeyboardVisibilityController _keyboardVisibilityController;
  final FocusNode _searchFocusNode = FocusNode();
  bool _isKeyboardVisible = false;

  bool get isDebouncing => _isDebouncing;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadVisions();
    });
    
    // Initialize keyboard visibility controller
    _keyboardVisibilityController = KeyboardVisibilityController();
    _keyboardVisibilityController.onChange.listen((bool visible) {
      if (mounted) {
        setState(() {
          _isKeyboardVisible = visible;
        });
      }
    });
    
    // Setup focus change listener
    _searchFocusNode.addListener(() {
      setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_visionProviderInitialized) {
      _visionProvider = Provider.of<VisionProvider>(context, listen: false);
      _visionProviderInitialized = true;
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _debouncer.cancel();
    _cancelCurrentOperation();
    _visionProvider.cancelCreatorVisionsRequests();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _cancelCurrentOperation() {
    if (_currentOperation != null) {
      print('Cancelling active network request');
      _currentOperation!.cancel();
      _currentOperation = null;
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels ==
        _scrollController.position.maxScrollExtent) {
      if (_hasMoreItems) {
        _loadMoreVisions();
      }
    }
  }

  Future<void> _loadMoreVisions() async {
    if (!_isLoading) {
      _loadVisions(clearExisting: false);
    }
  }

  Future<void> _loadVisions({bool clearExisting = true}) async {
    final int requestId = ++_activeRequestId;
    print('Starting _loadVisions with requestId: $requestId, clearExisting: $clearExisting');
    
    _cancelCurrentOperation();
    _visionProvider.cancelCreatorVisionsRequests();
    
    if (!clearExisting && _isLoading) {
      print('Skipping pagination request while already loading');
      return;
    }
    
    if (clearExisting) {
      _currentPage = 1;
      
      if (_visionProvider.getCreatorVisions(widget.creatorId).isNotEmpty) {
        print('Clearing creator visions in _loadVisions');
        _visionProvider.clearCreatorVisions(widget.creatorId);
      }
      
      _hasMoreItems = true;
    }
    
    setState(() {
      _isLoading = true;
    });

    try {
      print('Loading visions: page $_currentPage, clearExisting: $clearExisting, requestId: $requestId, searchQuery: "$_searchQuery"');
      
      final bool isSearching = _searchQuery.isNotEmpty;
      final bool isFiltering = _selectedHashtags.isNotEmpty || _startDate != null || _endDate != null || _sortBy != 'Newest';
      
      Future<List<Vision>> fetchFunction;
      
      if (isSearching || isFiltering) {
        print('Loading filtered visions: page $_currentPage, search: "$_searchQuery"');
        fetchFunction = _visionProvider.getFilteredVisions(
          creatorId: widget.creatorId,
          startDate: _startDate,
          endDate: _endDate,
          draftsOnly: _draftsOnly,
          sortBy: _sortBy,
          searchQuery: _searchQuery,
          page: _currentPage,
          hashtags: _selectedHashtags,
          clearExisting: clearExisting,
        );
      } else {
        print('Loading creator visions: page $_currentPage');
        fetchFunction = _visionProvider.getVisionsByCreator(
          widget.creatorId,
          page: _currentPage,
          clearExisting: clearExisting,
          isCreatorVisions: true,
        );
      }
      
      _currentOperation = CancelableOperation.fromFuture(
        fetchFunction,
        onCancel: () {
          print('Vision fetch operation was cancelled');
        },
      );
      
      final results = await _currentOperation!.valueOrCancellation([]);
      
      if (results == null) {
        print('Request $requestId was cancelled');
        return;
      }

      if (requestId != _activeRequestId) {
        print('Request $requestId was canceled by a newer request (current: $_activeRequestId)');
        return;
      }

      print('Request $requestId completed successfully with ${results.length} results');
      
      setState(() {
        _isLoading = false;
        if (!clearExisting && results.isNotEmpty) {
          _currentPage++;
        }
        
        _hasMoreItems = results.isNotEmpty && results.length >= 10;
        if (!_hasMoreItems) {
          print('No more items to load: received ${results.length} items');
        }
      });
    } catch (error) {
      if (requestId != _activeRequestId) {
        print('Request $requestId error was ignored due to cancellation');
        return;
      }
      
      bool isCancellationError = error.toString().toLowerCase().contains('cancel');
      bool isNoMoreContentError = error.toString().contains('status code of 400');
      
      print('Error in request $requestId: $error');
      
      setState(() {
        _isLoading = false;
        
        if (isNoMoreContentError) {
          _hasMoreItems = false;
          print('Detected end of content: no more pages available');
        } else if (!isCancellationError) {
          _hasMoreItems = false;
        }
      });
      
      if (!isNoMoreContentError && !isCancellationError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading POVs: ${error.toString()}')),
        );
      }
    }
  }

  void _onSearchChanged(String value) {
    _debouncer.cancel();
    _cancelCurrentOperation();
    _visionProvider.cancelCreatorVisionsRequests();
    
    setState(() {
      _searchQuery = value;
      _isDebouncing = true;
    });
    
    _debouncer.debounce(
      duration: const Duration(milliseconds: 500),
      onDebounce: () {
        print('Debounce complete for search: "$value"');
        
        setState(() {
          _isDebouncing = false;
        });
        
        final int requestId = ++_activeRequestId;
        print('Search request starting with requestId: $requestId');
        
        _visionProvider.clearCreatorVisions(widget.creatorId);
        
        setState(() {
          if (value.trim().isEmpty) {
            _isFiltered = _selectedHashtags.isNotEmpty || _startDate != null || _endDate != null || _sortBy != 'Newest';
          } else {
            _isFiltered = true;
          }
          _isLoading = true;
        });
        
        if (value.trim().isEmpty) {
          _loadVisions(clearExisting: true);
        } else {
          print('Executing search for "$value" with requestId: $requestId');
          _loadVisions(clearExisting: true);
        }
      },
    );
  }

  void _showDraftsBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const DraftsBottomSheet(),
    );
  }
  
  // Toggle between list and grid view
  void _toggleViewMode() {
    setState(() {
      _isGridView = !_isGridView;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Column(
        children: [
          const SizedBox(height: 20),
          _buildSearchBar(),
          const SizedBox(height: 12),
          Expanded(
            child: _buildVisionList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    final colorScheme = Theme.of(context).colorScheme;
    final bool isSearching = _searchQuery.isNotEmpty;
    final bool isActivelyLoading = isSearching && _isLoading && !isDebouncing;

    return GestureDetector(
      onTap: () {
        // This is a no-op to prevent taps from bubbling through
      },
      behavior: HitTestBehavior.translucent,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30.r),
                      boxShadow: [
                        BoxShadow(
                          color: colorScheme.shadow.withOpacity(0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: _searchController,
                      focusNode: _searchFocusNode,
                      style: TextStyle(
                        color: colorScheme.onSurface,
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
                      keyboardType: TextInputType.text,
                      decoration: InputDecoration(
                        hintText: 'Search your POVs',
                        hintStyle: TextStyle(
                          color: colorScheme.onSurface.withOpacity(0.6),
                          fontFamily: 'GilroyRegular',
                          fontFamilyFallback: [
                            'Apple Color Emoji', 
                            'Segoe UI Emoji', 
                            'Noto Color Emoji', 
                            'Android Emoji', 
                            'EmojiSymbols'
                          ],
                        ),
                        prefixIcon: Icon(Icons.search, color: colorScheme.onSurface),
                        suffixIcon: isDebouncing
                            ? Padding(
                                padding: EdgeInsets.all(14.0.w),
                                child: Text(
                                  'Typing...',
                                  style: TextStyle(
                                    color: colorScheme.onSurface.withOpacity(0.5),
                                    fontSize: 12.sp,
                                  ),
                                ),
                              )
                            : isActivelyLoading
                                ? SizedBox(
                                    width: 24.w,
                                    height: 24.h,
                                    child: Padding(
                                      padding: EdgeInsets.all(8.0.w),
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: colorScheme.primary,
                                      ),
                                    ),
                                  )
                                : isSearching
                                    ? IconButton(
                                        icon: Icon(Icons.clear, color: colorScheme.onSurface),
                                        onPressed: () {
                                          _searchController.clear();
                                          _onSearchChanged('');
                                          // Hide keyboard when clearing search
                                          if (_isKeyboardVisible) {
                                            FocusScope.of(context).unfocus();
                                          }
                                        },
                                      )
                                    : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30.r),
                          borderSide: BorderSide(color: colorScheme.outline),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30.r),
                          borderSide: BorderSide(
                            color: (_isFiltered && _searchQuery.isNotEmpty) || isDebouncing
                                ? colorScheme.primary.withOpacity(isDebouncing ? 0.5 : 1.0)
                                : colorScheme.outline,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30.r),
                          borderSide: BorderSide(
                            color: isDebouncing 
                                ? colorScheme.primary.withOpacity(0.5)
                                : colorScheme.primary,
                            width: isDebouncing ? 1.0 : 2.0,
                          ),
                        ),
                        filled: true,
                        fillColor: colorScheme.surface,
                      ),
                      onChanged: _onSearchChanged,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.video_file_outlined,
                    color: colorScheme.onSurface,
                    size: 24.sp,
                  ),
                  onPressed: () {
                    // Hide keyboard when tapping icon buttons
                    if (_isKeyboardVisible) {
                      FocusScope.of(context).unfocus();
                    }
                    _showDraftsBottomSheet();
                  },
                ),
                IconButton(
                  icon: Icon(
                    Icons.filter_list,
                    color: _isFiltered && _selectedHashtags.isNotEmpty || _startDate != null || _endDate != null || _sortBy != 'Newest'
                        ? colorScheme.primary
                        : colorScheme.onSurface,
                    size: 24.sp,
                  ),
                  onPressed: () async {
                    // Hide keyboard when tapping filter
                    if (_isKeyboardVisible) {
                      FocusScope.of(context).unfocus();
                    }
                    
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => FilterSortScreen(
                          startDate: _startDate,
                          endDate: _endDate,
                          sortBy: _sortBy,
                          hashtags: _selectedHashtags,
                          isFiltered: _isFiltered,
                        ),
                      ),
                    );

                    if (result != null) {
                      final prevStartDate = _startDate;
                      final prevEndDate = _endDate;
                      final prevSortBy = _sortBy;
                      final prevHashtags = List<String>.from(_selectedHashtags);
                      
                      setState(() {
                        _startDate = result['startDate'];
                        _endDate = result['endDate'];
                        _sortBy = result['sortBy'];
                        _selectedHashtags = List<String>.from(result['hashtags'] ?? []);
                        
                        _isFiltered = _startDate != null || 
                                     _endDate != null || 
                                     _sortBy != 'Newest' || 
                                     _selectedHashtags.isNotEmpty;
                      });

                      final hasChanged = prevStartDate != _startDate ||
                                       prevEndDate != _endDate ||
                                       prevSortBy != _sortBy ||
                                       !listEquals(prevHashtags, _selectedHashtags);
                      
                      if (hasChanged) {
                        print('Filters changed, reloading visions');
                        _loadVisions(clearExisting: true);
                      } else {
                        print('No filter changes detected');
                      }
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            // View mode toggle + results count row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Consumer<VisionProvider>(
                  builder: (context, visionProvider, _) {
                    final visions = visionProvider.getCreatorVisions(widget.creatorId);
                    return Padding(
                      padding: const EdgeInsets.only(left: 12.0),
                      child: Text(
                        '${visions.length} POVs',
                        style: TextStyle(
                          color: colorScheme.onSurface.withOpacity(0.7),
                          fontSize: 14,
                          fontFamily: AppFonts.gilroyMedium,
                          fontFamilyFallback: [
                            'Apple Color Emoji', 
                            'Segoe UI Emoji', 
                            'Noto Color Emoji', 
                            'Android Emoji', 
                            'EmojiSymbols'
                          ],
                        ),
                      ),
                    );
                  },
                ),
                Row(
                  children: [
                    // List view toggle
                    IconButton(
                      icon: Icon(
                        Icons.view_list,
                        color: !_isGridView ? colorScheme.primary : colorScheme.onSurface.withOpacity(0.5),
                      ),
                      onPressed: _isGridView ? _toggleViewMode : null,
                    ),
                    // Grid view toggle
                    IconButton(
                      icon: Icon(
                        Icons.grid_view,
                        color: _isGridView ? colorScheme.primary : colorScheme.onSurface.withOpacity(0.5),
                      ),
                      onPressed: !_isGridView ? _toggleViewMode : null,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVisionList() {
    final colorScheme = Theme.of(context).colorScheme;

    return Consumer<VisionProvider>(
      builder: (context, visionProvider, child) {
        print('Building vision list: isLoading=${_isLoading}, currentPage=${_currentPage}');
        
        List<Vision> visions = [];
        if (_draftsOnly) {
          visions = visionProvider.draftVisions
              .map((draft) => Vision(
                    pk: draft.key,
                    title: draft.title,
                    thumbnail: draft.thumbnailPath,
                    creator: null,
                    views: 0,
                    url: draft.videoPath,
                    likes: 0,
                    live: false,
                    aspectRatio: draft.aspectRatio,
                    stereoMapping: draft.stereoMapping,
                    description: draft.description,
                    status: 'draft',
                    isLocked: false,
                    isLiked: false,
                    createdAt: draft.createdAt,
                    isInteractive: draft.storyNodes != null,
                    storyNodes: draft.storyNodes,
                    interests: draft.hashtags,
                  ))
              .toList();
        } else {
          visions = visionProvider.getCreatorVisions(widget.creatorId);
        }
        
        print('Visions loaded: ${visions.length}, hasError=${visionProvider.hasError}');

        // Always show shimmer loading when loading, regardless of errors
        if (_isLoading && visions.isEmpty) {
          String loadingMessage = _isFiltered || _selectedHashtags.isNotEmpty || _searchQuery.isNotEmpty 
              ? "searching/filtering" 
              : "initial load";
          print('Showing shimmer loading for $loadingMessage');
          
          if (_isGridView) {
            return GridView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.75,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: 6,
              itemBuilder: (context, index) {
                return Shimmer.fromColors(
                  baseColor: colorScheme.surface,
                  highlightColor: colorScheme.surfaceVariant,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              },
            );
          } else {
            return ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: 5,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Shimmer.fromColors(
                    baseColor: colorScheme.surface,
                    highlightColor: colorScheme.surfaceVariant,
                    child: Container(
                      height: 150,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                );
              },
            );
          }
        }

        // Only show error state for non-cancellation errors AND non-pagination errors (400 errors)
        bool isCancellationError = visionProvider.errorMessage != null && 
                                   visionProvider.errorMessage!.toLowerCase().contains('cancel');
        bool isNoMoreContentError = visionProvider.errorMessage != null &&
                                  visionProvider.errorMessage!.contains('status code of 400');
        
        if (visionProvider.hasError && !isCancellationError && !isNoMoreContentError && !_isLoading && visions.isEmpty) {
          return Card(
            margin: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 48,
                    color: colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading POVs',
                    style: TextStyle(
                      color: colorScheme.onSurface,
                      fontSize: 16,
                      fontFamily: AppFonts.gilroyBold,
                      fontFamilyFallback: [
                        'Apple Color Emoji', 
                        'Segoe UI Emoji', 
                        'Noto Color Emoji', 
                        'Android Emoji', 
                        'EmojiSymbols'
                      ],
                    ),
                  ),
                  if (visionProvider.errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        visionProvider.errorMessage!,
                        style: TextStyle(
                          color: colorScheme.onSurface,
                          fontSize: 14,
                          fontFamilyFallback: [
                            'Apple Color Emoji', 
                            'Segoe UI Emoji', 
                            'Noto Color Emoji', 
                            'Android Emoji', 
                            'EmojiSymbols'
                          ],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
            ),
          );
        }

        if (visions.isEmpty && !_isLoading) {
          String emptyMessage = 'Start creating POVs to see them here';
          if (_draftsOnly) {
            emptyMessage = 'No drafts yet';
          } else if (_isFiltered || _selectedHashtags.isNotEmpty || _searchQuery.isNotEmpty) {
            emptyMessage = 'No POVs match your current filters';
          }

          return RefreshIndicator(
            onRefresh: () async {
              await _loadVisions(clearExisting: true);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: MediaQuery.of(context).size.height * 0.7,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.video_library_outlined,
                          size: 48,
                          color: colorScheme.onSurface.withOpacity(0.5),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          emptyMessage,
                          style: TextStyle(
                            color: colorScheme.onSurface,
                            fontSize: 16,
                            fontFamily: AppFonts.gilroyMedium,
                            fontFamilyFallback: [
                              'Apple Color Emoji', 
                              'Segoe UI Emoji', 
                              'Noto Color Emoji', 
                              'Android Emoji', 
                              'EmojiSymbols'
                            ],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            await _loadVisions(clearExisting: true);
          },
          child: _isGridView 
              ? GridView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.75,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: visions.length + (_isLoading ? 2 : 0),
                  itemBuilder: (context, index) {
                    if (index >= visions.length) {
                      return Shimmer.fromColors(
                        baseColor: colorScheme.surface,
                        highlightColor: colorScheme.surfaceVariant,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      );
                    }

                    final vision = visions[index];
                    return CreatorVisionGridCard(
                      vision: vision,
                    );
                  },
                )
              : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: visions.length + (_isLoading ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == visions.length) {
                      return Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Shimmer.fromColors(
                          baseColor: colorScheme.surface,
                          highlightColor: colorScheme.surfaceVariant,
                          child: Container(
                            height: 150,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      );
                    }

                    final vision = visions[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: CreatorVisionCard(
                        vision: vision,
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
