import 'package:flutter/material.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/EventProvider.dart';
import 'package:pov/models/event.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/widgets/creator/creator_event_card.dart';
import 'package:pov/widgets/creator/creator_info_item.dart';
import 'package:pov/screens/spectator_screens/event_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';
import 'package:pov/utils/image_utils.dart';
import 'package:cached_network_image/cached_network_image.dart';

class MyCalendarScreen extends StatefulWidget {
  const MyCalendarScreen({super.key});

  @override
  _MyCalendarScreenState createState() => _MyCalendarScreenState();
}

class _MyCalendarScreenState extends State<MyCalendarScreen> {
  DateTime _selectedDate = DateTime.now();
  List<Event> _events = [];
  bool _isLoadingEvents = true;
  Set<int> _cancellingEventIds = {};  // Track events being cancelled
  final ScrollController _scrollController = ScrollController();
  bool _showScrollToTop = false;
  int? _creatorId;

  @override
  void initState() {
    super.initState();
    _loadCreatorId();
    _initialLoad();
    _scrollController.addListener(_onScroll);
  }

  void _initialLoad() async {
    _loadCreatorId();
    await _loadMonthEvents();
    if (mounted) {
      _loadEvents();
    }
  }

  void _loadCreatorId() async {
    final sharedPreferences = await SharedPreferences.getInstance();
    final userId = sharedPreferences.getInt('user_id');  

    if (mounted) {
      setState(() {
        _creatorId = userId;
      });
    }
    return;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.offset > 200 && !_showScrollToTop) {
      setState(() => _showScrollToTop = true);
    } else if (_scrollController.offset <= 200 && _showScrollToTop) {
      setState(() => _showScrollToTop = false);
    }
  }

  void _scrollToTop() {
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _loadEvents() {
    setState(() {
      _isLoadingEvents = true;
      _events = []; // Clear existing events
    });

    final eventProvider = Provider.of<EventProvider>(context, listen: false);
    final dateKey = "${_selectedDate.year}-${_selectedDate.month}-${_selectedDate.day}";
    final events = eventProvider.getEventsForDay(_selectedDate);
    
    // Remove duplicates by event ID
    final uniqueEvents = <Event>[];
    final seenIds = <int>{};
    
    for (var event in events) {
      if (!seenIds.contains(event.pk)) {
        uniqueEvents.add(event);
        seenIds.add(event.pk);
      }
    }
    
    setState(() {
      _events = uniqueEvents;
      _isLoadingEvents = false;
    });
    print('Loaded ${_events.length} events for $dateKey');
  }

  Future<void> _loadMonthEvents() async {
    print('Loading events for month: ${_selectedDate.year}-${_selectedDate.month}');
    final eventProvider = Provider.of<EventProvider>(context, listen: false);

    final sharedPreferences = await SharedPreferences.getInstance();
    final creatorId = sharedPreferences.getInt('user_id');

    if (creatorId != null) {
      await eventProvider.fetchCreatorEventsByMonth(
        creatorId,
        _selectedDate.year,
        _selectedDate.month,
      );
    }
    return;
  }

  void _onMonthChanged(DateTime newDate) {
    print('Month changed to: ${newDate.year}-${newDate.month}');
    setState(() {
      _selectedDate = DateTime(newDate.year, newDate.month, 1);
      _events = []; // Clear current events when month changes
      _isLoadingEvents = true;
    });
    
    final eventProvider = Provider.of<EventProvider>(context, listen: false);
    if (_creatorId != null) {
      print('Fetching events for creator: ${_creatorId}');
      eventProvider.fetchCreatorEventsByMonth(
        _creatorId!,
        _selectedDate.year,
        _selectedDate.month,
      ).then((_) {
        if (mounted) {
          _loadEvents();
        }
      });
    } else {
      // If creator ID is not available yet, just reset loading state
      setState(() {
        _isLoadingEvents = false;
      });
    }
  }

  void _showDeleteConfirmation(Event event) {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Cancel Event'),
        content: Text('Are you sure you want to cancel "${event.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'No',
              style: TextStyle(color: theme.colorScheme.onSurface),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context); // Close dialog
              
              // Set loading state for this event
              setState(() {
                _cancellingEventIds.add(event.pk);
              });
              
              final eventProvider = Provider.of<EventProvider>(context, listen: false);
              final success = await eventProvider.deleteEvent(event.pk);
              
              if (mounted) {
                // Remove loading state
                setState(() {
                  _cancellingEventIds.remove(event.pk);
                  if (success) {
                    _events = _events.where((e) => e.pk != event.pk).toList();
                  }
                });
                
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success ? 'Event cancelled successfully' : 'Failed to cancel event',
                    ),
                    backgroundColor: success ? theme.colorScheme.primary : theme.colorScheme.error,
                  ),
                );
                
                if (success) {
                  _loadMonthEvents(); // Refresh the calendar dots
                }
              }
            },
            child: Text(
              'Yes',
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              controller: _scrollController,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildCalendar(),
                    const SizedBox(height: 24),
                    _isLoadingEvents
                        ? _buildLoadingIndicator()
                        : (_events.isEmpty
                            ? _buildNoEventsPrompt()
                            : ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                itemCount: _events.length,
                                itemBuilder: (context, index) {
                                  final event = _events[index];
                                  return GestureDetector(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              EventDetailScreen(event: event),
                                        ),
                                      );
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                            color: theme.colorScheme.outlineVariant,
                                            width: 1,
                                          ),
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                        child: Stack(
                                          children: [
                                            Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                // Thumbnail
                                                ClipRRect(
                                                  borderRadius: const BorderRadius.only(
                                                    topLeft: Radius.circular(15),
                                                    bottomLeft: Radius.circular(15),
                                                  ),
                                                  child: SizedBox(
                                                    width: 120,
                                                    height: 184,
                                                    child: event.thumbnail != null && event.thumbnail!.isNotEmpty
                                                        ? ImageUtils.buildCachedNetworkImage(
                                                            imageUrl: event.thumbnail,
                                                            width: 120,
                                                            height: 184,
                                                            backgroundColor: theme.colorScheme.surfaceVariant,
                                                          )
                                                        : Container(
                                                            color: theme.colorScheme.surfaceVariant,
                                                            child: Icon(
                                                              Icons.event,
                                                              size: 32,
                                                              color: theme.colorScheme.onSurfaceVariant,
                                                            ),
                                                          ),
                                                  ),
                                                ),
                                                Expanded(
                                                  child: Padding(
                                                    padding: const EdgeInsets.all(16),
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Text(
                                                          _formatEventDateTime(event.startTime),
                                                          style: TextStyle(
                                                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                                                            fontSize: 14,
                                                            fontFamily: AppFonts.gilroyMedium,
                                                          ),
                                                        ),
                                                        const SizedBox(height: 8),
                                                        Text(
                                                          event.title,
                                                          maxLines: 2,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: TextStyle(
                                                            color: theme.colorScheme.onSurface,
                                                            fontSize: 14,
                                                            fontFamily: AppFonts.gilroyBold,
                                                          ),
                                                        ),
                                                        const SizedBox(height: 12),
                                                        LocalizedText(
                                                          AppStrings.hostedBy,
                                                          style: TextStyle(
                                                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                                                            fontSize: 12,
                                                            fontFamily: AppFonts.gilroyMedium,
                                                          ),
                                                        ),
                                                        const SizedBox(height: 8),
                                                        if (event.creator != null)
                                                          CreatorInfoItem(
                                                            creator: event.creator!,
                                                            isHost: true,
                                                          ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            Positioned(
                                              top: 0,
                                              bottom: 0,
                                              right: 8,
                                              child: Center(
                                                child: Container(
                                                  width: 40,
                                                  height: 40,
                                                  decoration: BoxDecoration(
                                                    color: theme.colorScheme.surfaceVariant.withOpacity(0.8),
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: _cancellingEventIds.contains(event.pk)
                                                    ? Padding(
                                                        padding: const EdgeInsets.all(8.0),
                                                        child: CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                          valueColor: AlwaysStoppedAnimation<Color>(
                                                            theme.colorScheme.onSurfaceVariant,
                                                          ),
                                                        ),
                                                      )
                                                    : IconButton(
                                                        icon: Icon(
                                                          Icons.block,
                                                          color: theme.colorScheme.onSurfaceVariant,
                                                          size: 20,
                                                        ),
                                                        onPressed: () {
                                                          _showDeleteConfirmation(event);
                                                        },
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
                              )),
                  ],
                ),
              ),
            ),
            if (_showScrollToTop)
              Positioned(
                right: 16,
                bottom: 16,
                child: FloatingActionButton(
                  mini: true,
                  onPressed: _scrollToTop,
                  backgroundColor: theme.colorScheme.primary,
                  child: Icon(
                    Icons.keyboard_arrow_up,
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendar() {
    final theme = Theme.of(context);
    final eventProvider = Provider.of<EventProvider>(context);
    final daysWithEvents = eventProvider.getEventDaysForMonth(
      _selectedDate.year,
      _selectedDate.month,
    );
    
    print('Building calendar for ${_selectedDate.year}-${_selectedDate.month}');
    print('Days with events: ${daysWithEvents.toList()..sort()}');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: Icon(Icons.chevron_left,
                    color: _isLoadingEvents 
                        ? theme.colorScheme.onSurface.withOpacity(0.3)
                        : theme.colorScheme.onSurface),
                onPressed: _isLoadingEvents
                    ? null
                    : () {
                        final newDate = DateTime(
                          _selectedDate.year,
                          _selectedDate.month - 1,
                          1,
                        );
                        _onMonthChanged(newDate);
                      },
              ),
              Text(
                '${_selectedDate.year} ${_getMonthName(_selectedDate.month)}',
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontSize: 18,
                  fontFamily: AppFonts.gilroyBold,
                ),
              ),
              IconButton(
                icon: Icon(Icons.chevron_right,
                    color: _isLoadingEvents 
                        ? theme.colorScheme.onSurface.withOpacity(0.3)
                        : theme.colorScheme.onSurface),
                onPressed: _isLoadingEvents
                    ? null
                    : () {
                        final newDate = DateTime(
                          _selectedDate.year,
                          _selectedDate.month + 1,
                          1,
                        );
                        _onMonthChanged(newDate);
                      },
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildCalendarGrid(daysWithEvents),
        ],
      ),
    );
  }

  Widget _buildCalendarGrid(Set<int> daysWithEvents) {
    final theme = Theme.of(context);
    List<String> days = ['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: days
              .map((day) => SizedBox(
                    width: 32,
                    child: Text(
                      day,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                        fontSize: 12,
                        fontFamily: AppFonts.gilroyMedium,
                      ),
                    ),
                  ))
              .toList(),
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            childAspectRatio: 1,
          ),
          itemCount: _getDaysInMonth(_selectedDate.year, _selectedDate.month) +
              _getFirstDayOfWeekFromMonth(
                  _selectedDate.year, _selectedDate.month),
          itemBuilder: (context, index) {
            int day = index +
                1 -
                _getFirstDayOfWeekFromMonth(
                    _selectedDate.year, _selectedDate.month);
            bool isCurrentMonth = day > 0 &&
                day <= _getDaysInMonth(_selectedDate.year, _selectedDate.month);
            bool isToday = day == DateTime.now().day &&
                _selectedDate.month == DateTime.now().month &&
                _selectedDate.year == DateTime.now().year;
            bool isSelected = day == _selectedDate.day;
            bool hasEvents = isCurrentMonth && daysWithEvents.contains(day);

            if (hasEvents) {
              print('Day $day has events');
            }

            return GestureDetector(
              onTap: isCurrentMonth
                  ? () {
                      setState(() {
                        _selectedDate = DateTime(
                            _selectedDate.year, _selectedDate.month, day);
                      });
                      _loadEvents();
                    }
                  : null,
              child: Container(
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected
                            ? theme.colorScheme.primary
                            : (isToday
                                ? theme.colorScheme.secondary
                                : Colors.transparent),
                      ),
                      child: Center(
                        child: Text(
                          isCurrentMonth ? day.toString() : '',
                          style: TextStyle(
                            color: isSelected
                                ? theme.colorScheme.onPrimary
                                : (isCurrentMonth
                                    ? theme.colorScheme.onSurface
                                    : theme.colorScheme.onSurface
                                        .withOpacity(0.4)),
                            fontSize: 14,
                            fontFamily: AppFonts.gilroyMedium,
                          ),
                        ),
                      ),
                    ),
                    if (hasEvents)
                      Container(
                        width: 4,
                        height: 4,
                        margin: const EdgeInsets.only(top: 2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? theme.colorScheme.onPrimary
                              : theme.colorScheme.primary,
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildNoEventsPrompt() {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.event_busy,
              size: 48,
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
            const SizedBox(height: 16),
            Text(
              'No Scheduled Events',
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontSize: 18,
                fontFamily: AppFonts.gilroyBold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'There are no events scheduled for this day',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
                fontSize: 14,
                fontFamily: AppFonts.gilroyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
            ),
            const SizedBox(height: 16),
            Text(
              'Loading Events...',
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontSize: 16,
                fontFamily: AppFonts.gilroyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getMonthName(int month) {
    const monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return monthNames[month - 1];
  }

  int _getDaysInMonth(int year, int month) {
    return DateTime(year, month + 1, 0).day;
  }

  int _getFirstDayOfWeekFromMonth(int year, int month) {
    return DateTime(year, month, 1).weekday % 7;
  }

  String _formatEventDateTime(DateTime eventTime) {
    // Convert UTC time to local time
    final localTime = eventTime.toLocal();
    
    // Get the day of week (e.g., 'MON', 'TUE', etc.)
    // DateTime.weekday returns 1 for Monday, 2 for Tuesday, etc.
    final List<String> weekdays = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    final String dayOfWeek = weekdays[(localTime.weekday - 1)];
    
    // Get the month (e.g., 'JAN', 'FEB', etc.)
    final List<String> months = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
    final String month = months[localTime.month - 1];
    
    // Format the hour and minute
    final String hour = localTime.hour.toString().padLeft(2, '0');
    final String minute = localTime.minute.toString().padLeft(2, '0');
    
    // Construct the formatted string
    return '$dayOfWeek, $month ${localTime.day} • $hour:$minute';
  }
}
