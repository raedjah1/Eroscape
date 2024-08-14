import 'package:flutter/material.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';

class MyCalendarScreen extends StatelessWidget {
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
              Icon(Icons.chevron_left, color: Colors.white),
              Text(
                'June',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontFamily: AppFonts.gilroyBold,
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.white),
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
    List<String> dates = [
      '29', '30', '31', '1', '2', '3', '4',
      '6', '7', '8', '9', '10', '11', '12',
      '13', '14', '15', '16', '17', '18', '19',
      '20', '21', '22', '23', '24', '25', '26',
      '27', '28', '29', '30', '31', '1', '2'
    ];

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
          itemCount: dates.length,
          itemBuilder: (context, index) {
            bool isToday = dates[index] == '1';
            bool hasEvent = dates[index] == '9' || dates[index] == '18';
            bool isCurrentMonth = index >= 3 && index <= 32;
            
            return Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isToday ? const Color(0xFF9CCC65) : Colors.transparent,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    dates[index],
                    style: TextStyle(
                      color: isCurrentMonth 
                        ? (isToday ? Colors.black : Colors.white)
                        : Colors.grey,
                      fontSize: 14,
                      fontFamily: AppFonts.gilroyMedium,
                    ),
                  ),
                  if (hasEvent)
                    Positioned(
                      bottom: 2,
                      child: Container(
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF9CCC65),
                        ),
                      ),
                    ),
                ],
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
        itemCount: 10, // Placeholder item count
        itemBuilder: (context, index) {
          return Container(
            height: 100,
            margin: EdgeInsets.all(8),
            color: Colors.grey[800],
          );
        },
      ),
    );
  }
}