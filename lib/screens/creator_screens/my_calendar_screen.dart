import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/EventProvider.dart';
import 'package:pov/models/event.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/widgets/creator/creator_event_card.dart';

class MyCalendarScreen extends StatefulWidget {
  @override
  _MyCalendarScreenState createState() => _MyCalendarScreenState();
}

class _MyCalendarScreenState extends State<MyCalendarScreen> {
  DateTime _selectedDate = DateTime.now();
  List<Event> _events = [];
  bool _isLoadingEvents = false;

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  void _loadEvents() {
    setState(() {
      _isLoadingEvents = true;
    });

    final eventProvider = Provider.of<EventProvider>(context, listen: false);
    final creatorId = 1; // Replace with actual creator ID

    eventProvider
        .fetchCreatorEventsByDay(creatorId, _selectedDate)
        .then((fetchedEvents) {
      setState(() {
        _events = fetchedEvents;
        _isLoadingEvents = false;
      });
    }).catchError((error) {
      setState(() {
        _isLoadingEvents = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCalendar(),
              const SizedBox(height: 24),
              Expanded(child: _buildEventList()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCalendar() {
    final theme = Theme.of(context);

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
                    color: theme.colorScheme.onSurface),
                onPressed: () {
                  setState(() {
                    _selectedDate = DateTime(
                        _selectedDate.year, _selectedDate.month - 1, 1);
                  });
                  _loadEvents();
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
                    color: theme.colorScheme.onSurface),
                onPressed: () {
                  setState(() {
                    _selectedDate = DateTime(
                        _selectedDate.year, _selectedDate.month + 1, 1);
                  });
                  _loadEvents();
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildCalendarGrid(),
        ],
      ),
    );
  }

  Widget _buildCalendarGrid() {
    final theme = Theme.of(context);
    List<String> days = ['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: days
              .map((day) => Text(
                    day,
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                      fontSize: 12,
                      fontFamily: AppFonts.gilroyMedium,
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
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? theme.colorScheme.primary
                      : (isToday
                          ? theme.colorScheme.secondary
                          : Colors.transparent),
                ),
                child: Text(
                  isCurrentMonth ? day.toString() : '',
                  style: TextStyle(
                    color: isSelected
                        ? theme.colorScheme.onPrimary
                        : (isCurrentMonth
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurface.withOpacity(0.4)),
                    fontSize: 14,
                    fontFamily: AppFonts.gilroyMedium,
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildEventList() {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: _isLoadingEvents
          ? _buildLoadingIndicator()
          : (_events.isEmpty
              ? _buildNoEventsPrompt()
              : ListView.builder(
                  itemCount: _events.length,
                  itemBuilder: (context, index) {
                    return CreatorEventCard(
                      event: _events[index],
                      onTap: () {
                        print('Tapped on Event ${_events[index].title}');
                      },
                    );
                  },
                )),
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
              valueColor:
                  AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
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
}
