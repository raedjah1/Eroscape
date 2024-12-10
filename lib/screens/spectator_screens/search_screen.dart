import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/EventProvider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/models/event.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/widgets/events/EventCard.dart';
import 'package:pov/widgets/events/ShimmerEventCard.dart';
import 'package:pov/widgets/visions/VisionCard.dart';
import 'package:pov/widgets/searching/CreatorSearchCard.dart';
import 'package:pov/screens/spectator_screens/event_detail_screen.dart';
import 'package:pov/services/api/api_integration_service.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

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
  late APIIntegrationService apiService;

  @override
  void initState() {
    super.initState();
    apiService = Provider.of<APIIntegrationService>(context, listen: false);
  }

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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error performing search: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _handleReminder(Event event) async {
    try {
      final response =
          await apiService.eventService.addOrRemoveFromRemindMe(event.pk);
      if (response['error'] != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              event.isInRemindMeList ? 'Reminder removed' : 'Reminder set',
            ),
          ),
        );
      }
    } catch (error) {
      print('Error toggling reminder: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Failed to update reminder'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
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
                  ? ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: 3,
                      itemBuilder: (context, index) => const Padding(
                        padding: EdgeInsets.only(bottom: 16),
                        child: ShimmerEventCard(),
                      ),
                    )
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
              // TODO: Implement vision detail navigation when screen is available
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Vision detail coming soon')),
              );
            },
          ),
        );

      case 'Events':
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _events.length,
          itemBuilder: (context, index) => Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: EventCard(
              event: _events[index],
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => EventDetailScreen(
                      event: _events[index],
                    ),
                  ),
                );
              },
              onToggleReminder: () => _handleReminder(_events[index]),
            ),
          ),
        );

      case 'Creators':
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _creators.length,
          itemBuilder: (context, index) => CreatorSearchCard(
            creator: _creators[index],
            onTap: () {
              // TODO: Implement creator profile navigation when screen is available
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Creator profile coming soon')),
              );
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
