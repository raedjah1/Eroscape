import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/EventProvider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/models/event.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/widgets/events/EventCard.dart';
import 'package:pov/widgets/visions/VisionCard.dart';
import 'package:pov/widgets/searching/CreatorSearchCard.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({Key? key}) : super(key: key);

  @override
  _SearchScreenState createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedTab = 'POVs';
  List<Vision> _visions = [];
  List<Event> _events = [];
  List<Creator> _creators = [];
  bool _isLoading = false;

  Future<void> _performSearch(String query) async {
    if (query.isEmpty) return;

    setState(() => _isLoading = true);

    try {
      switch (_selectedTab) {
        case 'POVs':
          final visionProvider =
              Provider.of<VisionProvider>(context, listen: false);
          final results = await visionProvider.searchVisions(query);
          setState(() => _visions = results);
          break;

        case 'Events':
          final eventProvider =
              Provider.of<EventProvider>(context, listen: false);
          final results = await eventProvider.searchEvents(query);
          setState(() => _events = results);
          break;

        case 'Creators':
          final profileProvider =
              Provider.of<ProfileProvider>(context, listen: false);
          final results = await profileProvider.searchCreators(query);
          setState(() => _creators = results);
          break;
      }
    } catch (e) {
      print('Error performing search: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      body: SafeArea(
        child: Column(
          children: [
            // Search Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: _performSearch,
                        decoration: InputDecoration(
                          hintText: 'Type to Search',
                          border: InputBorder.none,
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 16),
                          suffixIcon: Icon(Icons.search,
                              color: theme.colorScheme.onSurface),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Tab Buttons
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: ['POVs', 'Events', 'Creators'].map((tab) {
                  final isSelected = _selectedTab == tab;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Container(
                        height: 40,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? theme.colorScheme.primary
                              : theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () {
                              setState(() {
                                _selectedTab = tab;
                                if (_searchController.text.isNotEmpty) {
                                  _performSearch(_searchController.text);
                                }
                              });
                            },
                            child: Center(
                              child: Text(
                                tab,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: isSelected
                                      ? theme.colorScheme.onPrimary
                                      : theme.colorScheme.onSurface,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            // Results
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _buildResults(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResults() {
    if (_searchController.text.isEmpty) {
      return const Center(
        child: Text('Start typing to search'),
      );
    }

    switch (_selectedTab) {
      case 'POVs':
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _visions.length,
          itemBuilder: (context, index) => VisionCard(
            vision: _visions[index],
            onPressed: () {
              // Navigate to vision detail
            },
          ),
        );

      case 'Events':
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _events.length,
          itemBuilder: (context, index) => EventCard(
            event: _events[index],
            onTap: () {
              // Navigate to event detail
            },
            onToggleReminder: () {
              // Toggle reminder
            },
          ),
        );

      case 'Creators':
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _creators.length,
          itemBuilder: (context, index) => CreatorSearchCard(
            creator: _creators[index],
            onTap: () {
              // Navigate to creator profile
            },
          ),
        );

      default:
        return const SizedBox.shrink();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
