import 'package:flutter/material.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:provider/provider.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/widgets/creator/creator_vision_card.dart';
import 'package:pov/screens/creator/filter_sort_screen.dart';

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
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels == _scrollController.position.maxScrollExtent) {
      _loadVisions();
    }
  }

  Future<void> _loadVisions() async {
    final visionProvider = context.read<VisionProvider>();
    if (_selectedHashtags.isNotEmpty) {
      await visionProvider.getVisionsByCreator(
        widget.creatorId,
        page: _currentPage,
        interest: _selectedHashtags.first,
      );
    } else {
      await visionProvider.getVisionsByCreator(widget.creatorId, page: _currentPage);
    }
    _currentPage++;
  }

  Future<void> _loadVisionsByInterest(String interest) async {
    final visionProvider = context.read<VisionProvider>();
    await visionProvider.getVisionsByCreator(
      widget.creatorId,
      page: _currentPage,
      interest: interest,
    );
    _currentPage++;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const SizedBox(height: 20),
          _buildSearchBar(),
          const SizedBox(height: 12),
          // _buildHashtagBar(),
          // const SizedBox(height: 20),
          Expanded(
            child: _buildVisionList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search your POVs',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              onChanged: (value) {
                // Implement search functionality
              },
            ),
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => FilterSortScreen(
                    startDate: _startDate,
                    endDate: _endDate,
                    draftsOnly: _draftsOnly,
                    sortBy: _sortBy,
                  ),
                ),
              );

              if (result != null) {
                setState(() {
                  _startDate = result['startDate'];
                  _endDate = result['endDate'];
                  _draftsOnly = result['draftsOnly'];
                  _sortBy = result['sortBy'];
                  _isFiltered = true;
                  _currentPage = 1;
                });
                _loadVisions();
              }
            },
          ),
        ],
      ),
    );
  }

  // Widget _buildHashtagBar() {
  //   List<String> hashtags = ['callofduty', 'vrgaming', 'physics']; // Add more hashtags as needed
  //   return SingleChildScrollView(
  //     scrollDirection: Axis.horizontal,
  //     child: Row(
  //       children: hashtags.map((tag) {
  //         bool isSelected = _selectedHashtags.contains(tag);
  //         return Padding(
  //           padding: const EdgeInsets.symmetric(horizontal: 4),
  //           child: FilterChip(
  //             label: Text('#$tag'),
  //             selected: isSelected,
  //             onDeleted: () {
  //               setState(() {
  //                 _selectedHashtags.remove(tag);
  //                 _currentPage = 1;
  //                 _loadVisions();
  //               });
  //             },
  //             onSelected: (selected) {
  //               setState(() {
  //                 if (selected) {
  //                   _selectedHashtags = [tag]; // Only allow one category at a time
  //                 } else {
  //                   _selectedHashtags.clear();
  //                 }
  //                 _currentPage = 1; // Reset page when changing category
  //                 _loadVisionsByInterest(tag);
  //               });
  //             },
  //           ),
  //         );
  //       }).toList(),
  //     ),
  //   );
  // }

  Widget _buildVisionList() {
    return Consumer<VisionProvider>(
      builder: (context, visionProvider, child) {
        Future<List<Vision>> visions;
        if (_isFiltered) {
          visions = visionProvider.getFilteredVisions(
            creatorId: widget.creatorId,
            startDate: _startDate,
            endDate: _endDate,
            draftsOnly: _draftsOnly,
            sortBy: _sortBy,
            page: _currentPage,
          );
        } else if (_selectedHashtags.isNotEmpty) {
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
            if (snapshot.connectionState == ConnectionState.waiting && _currentPage == 1) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error}'));
            }

            final visionList = snapshot.data ?? [];

            return ListView.builder(
              controller: _scrollController,
              itemCount: visionList.length + 1,
              itemBuilder: (context, index) {
                if (index < visionList.length) {
                  Vision vision = visionList[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                    child: CreatorVisionCard(
                      vision: vision,
                      onTap: () {
                        // Navigate to vision details screen
                      },
                    ),
                  );
                } else if (visionProvider.isLoading) {
                  return const Center(child: CircularProgressIndicator());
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
