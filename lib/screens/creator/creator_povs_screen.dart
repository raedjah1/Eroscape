import 'package:flutter/material.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:provider/provider.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/widgets/creator/creator_vision_card.dart';
import 'package:pov/screens/creator/filter_sort_screen.dart';
import 'package:pov/widgets/creator/drafts_bottom_sheet.dart';
import 'package:shimmer/shimmer.dart';
import 'dart:async';
import 'package:flutter/foundation.dart' show listEquals;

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
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadVisions();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels ==
        _scrollController.position.maxScrollExtent) {
      _loadVisions();
    }
  }

  Future<void> _loadVisions({bool refresh = false}) async {
    if (refresh) {
      setState(() {
        _currentPage = 1;
      });
    }

    if (!_isLoading) {
      setState(() {
        _isLoading = true;
      });

      try {
        final visionProvider = context.read<VisionProvider>();

        // Skip API calls if we only want drafts
        if (_draftsOnly) {
          await visionProvider.loadDraftVisions();
          setState(() {
            _isLoading = false;
          });
          return;
        }

        print('Loading visions: page $_currentPage, refresh: $refresh');
        
        if (_isFiltered ||
            _selectedHashtags.isNotEmpty ||
            _searchQuery.isNotEmpty) {
          print('Loading filtered visions: page $_currentPage');
          await visionProvider.getFilteredVisions(
            creatorId: widget.creatorId,
            startDate: _startDate,
            endDate: _endDate,
            draftsOnly: _draftsOnly,
            sortBy: _sortBy,
            searchQuery: _searchQuery,
            page: _currentPage,
            hashtags: _selectedHashtags,
          );
        } else {
          print('Loading creator visions: page $_currentPage');
          await visionProvider.getVisionsByCreator(
            widget.creatorId,
            page: _currentPage,
          );
        }

        setState(() {
          _isLoading = false;
          if (!refresh) {
            _currentPage++;
          }
        });
      } catch (error) {
        setState(() {
          _isLoading = false;
        });
        // Optionally show error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading POVs: ${error.toString()}')),
        );
      }
    }
  }

  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();

    if (value.trim().isEmpty) {
      setState(() {
        _searchQuery = '';
        _currentPage = 1;
        _isFiltered = false;
      });

      _loadVisions(refresh: true);

      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 500), () {
      setState(() {
        _searchQuery = value;
        _currentPage = 1;
        _isFiltered = true;
      });

      _loadVisions(refresh: true);
    });
  }

  void _showDraftsBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const DraftsBottomSheet(),
    );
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

    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              style: TextStyle(color: colorScheme.onSurface),
              decoration: InputDecoration(
                hintText: 'Search your POVs',
                hintStyle:
                    TextStyle(color: colorScheme.onSurface.withOpacity(0.6)),
                prefixIcon: Icon(Icons.search, color: colorScheme.onSurface),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide(color: colorScheme.outline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide(color: colorScheme.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide(color: colorScheme.primary),
                ),
                filled: true,
                fillColor: colorScheme.surface,
              ),
              onChanged: _onSearchChanged,
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.drafts_outlined,
              color: colorScheme.onSurface,
            ),
            onPressed: _showDraftsBottomSheet,
          ),
          IconButton(
            icon: Icon(
              Icons.filter_list,
              color: _isFiltered ? colorScheme.primary : colorScheme.onSurface,
            ),
            onPressed: () async {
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
                // Store the previous state to check if anything changed
                final prevStartDate = _startDate;
                final prevEndDate = _endDate;
                final prevSortBy = _sortBy;
                final prevHashtags = List<String>.from(_selectedHashtags);
                
                setState(() {
                  _startDate = result['startDate'];
                  _endDate = result['endDate'];
                  _sortBy = result['sortBy'];
                  _selectedHashtags = List<String>.from(result['hashtags'] ?? []);
                  
                  // Consider the state filtered if any filter or non-default sort is applied
                  _isFiltered = _startDate != null || 
                               _endDate != null || 
                               _sortBy != 'Newest' || 
                               _selectedHashtags.isNotEmpty;
                  
                  _currentPage = 1;
                });

                // Only reload if something actually changed
                final hasChanged = prevStartDate != _startDate ||
                                 prevEndDate != _endDate ||
                                 prevSortBy != _sortBy ||
                                 !listEquals(prevHashtags, _selectedHashtags);
                
                if (hasChanged) {
                  print('Filters changed, reloading visions');
                  await _loadVisions(refresh: true);
                } else {
                  print('No filter changes detected');
                }
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildVisionList() {
    final colorScheme = Theme.of(context).colorScheme;

    return Consumer<VisionProvider>(
      builder: (context, visionProvider, child) {
        print('Building vision list: isLoading=${_isLoading}, currentPage=${_currentPage}');
        
        // Only show full-screen shimmer on initial load
        if (_isLoading && _currentPage == 1 && visionProvider.getCreatorVisions(widget.creatorId).isEmpty) {
          print('Showing shimmer loading for initial page');
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: 5, // Show 5 shimmer items
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Shimmer.fromColors(
                  baseColor: colorScheme.surface,
                  highlightColor: colorScheme.surfaceVariant,
                  child: Container(
                    height: 200,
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

        if (visionProvider.hasError) {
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
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
            ),
          );
        }

        if (visions.isEmpty) {
          String emptyMessage = 'Start creating POVs to see them here';
          if (_draftsOnly) {
            emptyMessage = 'No drafts yet';
          } else if (_isFiltered || _selectedHashtags.isNotEmpty) {
            emptyMessage = 'No POVs match your current filters';
          }

          return Center(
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
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            await _loadVisions(refresh: true);
          },
          child: ListView.builder(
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
                      height: 200,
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
