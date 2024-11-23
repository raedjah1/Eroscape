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
    
    eventProvider.fetchCreatorEventsByDay(creatorId, _selectedDate).then((fetchedEvents) {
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
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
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
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A2A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left, color: Colors.white),
                onPressed: () {
                  setState(() {
                    _selectedDate = DateTime(_selectedDate.year, _selectedDate.month - 1, 1);
                  });
                  _loadEvents();
                },
              ),
              Text(
                '${_selectedDate.year} ${_getMonthName(_selectedDate.month)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontFamily: AppFonts.gilroyBold,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right, color: Colors.white),
                onPressed: () {
                  setState(() {
                    _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + 1, 1);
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
    List<String> days = ['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];
    
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: days.map((day) => Text(
            day,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
              fontFamily: AppFonts.gilroyMedium,
            ),
          )).toList(),
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            childAspectRatio: 1,
          ),
          itemCount: _getDaysInMonth(_selectedDate.year, _selectedDate.month) + _getFirstDayOfWeekFromMonth(_selectedDate.year, _selectedDate.month),
          itemBuilder: (context, index) {
            int day = index + 1 - _getFirstDayOfWeekFromMonth(_selectedDate.year, _selectedDate.month);
            bool isCurrentMonth = day > 0 && day <= _getDaysInMonth(_selectedDate.year, _selectedDate.month);
            bool isToday = day == DateTime.now().day && _selectedDate.month == DateTime.now().month && _selectedDate.year == DateTime.now().year;
            bool isSelected = day == _selectedDate.day;
            
            return GestureDetector(
              onTap: isCurrentMonth ? () {
                setState(() {
                  _selectedDate = DateTime(_selectedDate.year, _selectedDate.month, day);
                });
                _loadEvents();
              } : null,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? const Color(0xFF9CCC65) : (isToday ? Colors.grey : Colors.transparent),
                ),
                child: Text(
                  isCurrentMonth ? day.toString() : '',
                  style: TextStyle(
                    color: isSelected ? Colors.black : (isCurrentMonth ? Colors.white : Colors.grey),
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
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A2A),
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.event_busy,
              size: 48,
              color: Colors.grey[600],
            ),
            const SizedBox(height: 16),
            Text(
              'No Scheduled Events',
              style: TextStyle(
                color: Colors.grey[400],
                fontSize: 18,
                fontFamily: AppFonts.gilroyBold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'There are no events scheduled for this day',
              style: TextStyle(
                color: Colors.grey[600],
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF9CCC65)),
            ),
            const SizedBox(height: 16),
            Text(
              'Loading Events...',
              style: TextStyle(
                color: Colors.grey[400],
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
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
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