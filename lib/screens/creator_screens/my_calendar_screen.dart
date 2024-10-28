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

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  void _loadEvents() {
    final eventProvider = Provider.of<EventProvider>(context, listen: false);
    final creatorId = 1; // Replace with actual creator ID
    eventProvider.fetchEventsByCreator(creatorId).then((_) {
      setState(() {
        _events = eventProvider.getEventsByCreator(creatorId)
            .where((event) => event.startTime.day == _selectedDate.day &&
                              event.startTime.month == _selectedDate.month &&
                              event.startTime.year == _selectedDate.year)
            .toList();

      // Add test events
      if (_events.isEmpty) {
        _events.add(Event(
          pk: 1,
          title: "Test Event 1",
          description: "This is a test event",
          startTime: DateTime.now().add(Duration(days: 1)),
          isInRemindMeList: false,
          thumbnail: "https://images.pexels.com/photos/10125984/pexels-photo-10125984.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=2",
        ));
        
        _events.add(Event(
          pk: 2,
          title: "Test Event 2",
          description: "This is another test event",
          startTime: DateTime.now().add(Duration(days: 2)),
          isInRemindMeList: true,
          thumbnail: "https://images.pexels.com/photos/10125984/pexels-photo-10125984.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=2",
        ));

        // Print log
        print('Added 2 test events:');
        _events.forEach((event) => print('${event.title} - ${event.startTime}'));
      }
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
                icon: Icon(Icons.chevron_left, color: Colors.white),
                onPressed: () {
                  setState(() {
                    _selectedDate = DateTime(_selectedDate.year, _selectedDate.month - 1, 1);
                  });
                  _loadEvents();
                },
              ),
              Text(
                '${_selectedDate.year} ${_getMonthName(_selectedDate.month)}',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontFamily: AppFonts.gilroyBold,
                ),
              ),
              IconButton(
                icon: Icon(Icons.chevron_right, color: Colors.white),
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
            style: TextStyle(
              color: Colors.grey,
              fontSize: 12,
              fontFamily: AppFonts.gilroyMedium,
            ),
          )).toList(),
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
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
      child: ListView.builder(
        itemCount: _events.length,
        itemBuilder: (context, index) {
          return CreatorEventCard(
            event: _events[index],
            onTap: () {
              // Handle tap event
              print('Tapped on Event ${_events[index].title}');
            },
          );
        },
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