import 'package:flutter/material.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:provider/provider.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/widgets/creator/creator_vision_card.dart';
import 'package:pov/screens/creator/filter_sort_screen.dart';
import 'dart:async';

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

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.background,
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
                    draftsOnly: _draftsOnly,
                    sortBy: _sortBy,
                    hashtags: _selectedHashtags,
                    isFiltered: _isFiltered,
                  ),
                ),
              );

              if (result != null) {
                setState(() {
                  _startDate = result['startDate'];
                  _endDate = result['endDate'];
                  _draftsOnly = result['draftsOnly'];
                  _sortBy = result['sortBy'];
                  _selectedHashtags = result['hashtags'];
                  _isFiltered = result['startDate'] != null ||
                      result['endDate'] != null ||
                      result['draftsOnly'] ||
                      result['sortBy'] != 'Newest' ||
                      (result['hashtags'] as List).isNotEmpty;
                  _currentPage = 1;
                });

                _loadVisions(refresh: true);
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
        Future<List<Vision>> visions;
        String emptyMessage = 'Start creating POVs to see them here';

        if (_isFiltered) {
          emptyMessage = 'No POVs match your current filters';
          visions = visionProvider.getFilteredVisions(
            creatorId: widget.creatorId,
            startDate: _startDate,
            endDate: _endDate,
            draftsOnly: _draftsOnly,
            sortBy: _sortBy,
            searchQuery: _searchQuery,
            hashtags: _selectedHashtags,
            page: _currentPage,
          );
        } else if (_selectedHashtags.isNotEmpty) {
          emptyMessage = 'No POVs found with this hashtag';
          visions = visionProvider.getVisionsByCreator(
            widget.creatorId,
            interest: _selectedHashtags.first,
            page: _currentPage,
          );
        } else {
          visions = visionProvider.getVisionsByCreator(
            widget.creatorId,
            page: _currentPage,
          );
        }

        return FutureBuilder<List<Vision>>(
          future: visions,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                _currentPage == 1) {
              return Center(
                  child: CircularProgressIndicator(color: colorScheme.primary));
            }

            if (snapshot.hasError || visionProvider.hasError) {
              return Card(
                margin: const EdgeInsets.all(16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                color: colorScheme.surface,
                child: Padding(
                  padding: const EdgeInsets.all(36.0),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: colorScheme.error,
                          size: 48,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Failed to load POVs',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: colorScheme.onSurface,
                                    fontFamily: AppFonts.gilroyMedium,
                                  ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          visionProvider.errorMessage ??
                              snapshot.error.toString(),
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                color: colorScheme.onSurface.withOpacity(0.7),
                                fontFamily: AppFonts.gilroyRegular,
                              ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => _loadVisions(refresh: true),
                          icon:
                              Icon(Icons.refresh, color: colorScheme.onPrimary),
                          label: Text('Retry',
                              style: TextStyle(color: colorScheme.onPrimary)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colorScheme.primary,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            final visionList = snapshot.data ?? [];

            if (visionList.isEmpty) {
              return Card(
                margin: const EdgeInsets.all(16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                color: colorScheme.surface,
                child: Padding(
                  padding: const EdgeInsets.all(36.0),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.video_library_outlined,
                          color: colorScheme.onSurface.withOpacity(0.7),
                          size: 48,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No POVs available',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: colorScheme.onSurface,
                                    fontFamily: AppFonts.gilroyMedium,
                                  ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          emptyMessage,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                color: colorScheme.onSurface.withOpacity(0.7),
                                fontFamily: AppFonts.gilroyRegular,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            return ListView.builder(
              controller: _scrollController,
              itemCount: visionList.length + 1,
              itemBuilder: (context, index) {
                if (index < visionList.length) {
                  Vision vision = visionList[index];
                  return Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                    child: CreatorVisionCard(
                      vision: vision,
                      onTap: () {
                        // Navigate to vision details screen
                      },
                    ),
                  );
                } else if (visionProvider.isLoading) {
                  return Center(
                      child: CircularProgressIndicator(
                          color: colorScheme.primary));
                } else {
                  return const SizedBox.shrink();
                }
              },
            );
          },
        );
      },
    );
  }
}
