import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // For date formatting
import 'package:pov/models/event.dart';

class EventCard extends StatelessWidget {
  final Event event;
  final VoidCallback onTap;
  final VoidCallback onToggleReminder;

  const EventCard({
    Key? key,
    required this.event,
    required this.onTap,
    required this.onToggleReminder,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Format the start time
    final String formattedStartTime = DateFormat('MMM dd, yyyy - HH:mm').format(event.startTime);

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 200, // Fixed width for horizontal list
        child: Card(
          margin: const EdgeInsets.all(8.0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.0),
          ),
          elevation: 4.0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Thumbnail or Image
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16.0)),
                child: event.thumbnail != null && event.thumbnail!.isNotEmpty
                    ? Image.network(
                  event.thumbnail!,
                  height: 90.0, // Reduced height to free up space
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Image.asset(
                      'assets/images/spectate.jpeg',
                      height: 130.0, // Reduced height to free up space
                      width: double.infinity,
                      fit: BoxFit.cover,
                    );
                  },
                )
                    : Image.asset(
                  'assets/images/spectate.jpeg',
                  height: 90.0, // Reduced height to free up space
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(6.0), // Reduced padding
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Event title
                    Text(
                      event.title.isNotEmpty ? event.title : 'Untitled Event',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 14.0, // Reduced font size
                      ),
                      maxLines: 1, // Limit to 1 line to save space
                      overflow: TextOverflow.ellipsis, // Truncate if too long
                    ),
                    const SizedBox(height: 2.0), // Further reduced spacing
                    // Event time
                    Row(
                      children: [
                        Icon(Icons.schedule, size: 14.0, color: theme.colorScheme.onSurface.withOpacity(0.7)),
                        const SizedBox(width: 4.0),
                        Expanded(
                          child: Text(
                            formattedStartTime,
                            style: theme.textTheme.bodySmall,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2.0), // Further reduced spacing
                    // Live or VR tag and Reminder toggle
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            if (event.vision?.live == true)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  borderRadius: BorderRadius.circular(4.0),
                                ),
                                child: Text(
                                  'LIVE',
                                  style: theme.textTheme.bodySmall?.copyWith(color: Colors.white),
                                ),
                              ),
                            if (event.vision?.aspectRatio == 'VR180' || event.vision?.aspectRatio == 'VR360')
                              Container(
                                margin: const EdgeInsets.only(left: 6.0),
                                padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  borderRadius: BorderRadius.circular(4.0),
                                ),
                                child: Text(
                                  'VR',
                                  style: theme.textTheme.bodySmall?.copyWith(color: Colors.white),
                                ),
                              ),
                          ],
                        ),
                        IconButton(
                          icon: Icon(
                            event.isInRemindMeList ? Icons.notifications : Icons.notifications_none,
                            color: theme.colorScheme.primary,
                            size: 20.0, // Slightly reduced size
                          ),
                          onPressed: onToggleReminder,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
