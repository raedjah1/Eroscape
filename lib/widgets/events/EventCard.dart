import 'package:flutter/material.dart';
import 'package:pov/models/event.dart';
import 'package:pov/screens/spectator_screens/event_detail_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';

class EventCard extends StatefulWidget {
  final Event event;
  final VoidCallback onTap;
  final VoidCallback onToggleReminder;
  final double width;

  const EventCard({
    Key? key,
    required this.event,
    required this.onTap,
    required this.onToggleReminder,
    this.width = 250, // Reduced width for better horizontal scrolling
  }) : super(key: key);

  @override
  _EventCardState createState() => _EventCardState();
}

class _EventCardState extends State<EventCard> {
  bool _isReminded = false;

  @override
  void initState() {
    super.initState();
    _isReminded = widget.event.isInRemindMeList;
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final date = DateTime(dateTime.year, dateTime.month, dateTime.day);

    String dateText;
    if (date == today) {
      dateText = 'Today';
    } else if (date == tomorrow) {
      dateText = 'Tomorrow';
    } else {
      dateText = '${dateTime.month}/${dateTime.day}/${dateTime.year}';
    }

    final hour = dateTime.hour > 12 ? dateTime.hour - 12 : dateTime.hour;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = dateTime.hour >= 12 ? 'PM' : 'AM';

    return '$dateText · ${hour == 0 ? 12 : hour}:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: widget.width,
      margin: const EdgeInsets.only(right: 8), // Reduced margin
      child: Card(
        elevation: 0,
        color: theme.colorScheme.surface.withValues(),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8), // Smaller border radius
        ),
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => EventDetailScreen(event: widget.event),
              ),
            );
          },
          borderRadius: BorderRadius.circular(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(8)),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: CachedNetworkImage(
                        imageUrl: widget.event.thumbnail ?? '',
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => Container(
                          color: theme.colorScheme.surfaceContainerHighest,
                          child: Icon(Icons.event,
                              size: 32, // Smaller icon
                              color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ),
                    ),
                  ),
                  if (widget.event.vision?.live == true)
                    Positioned(
                      top: 4, // Reduced position
                      right: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2), // Reduced padding
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius:
                              BorderRadius.circular(2), // Smaller radius
                        ),
                        child: const Text(
                          'LIVE',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10, // Smaller font
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(8), // Reduced padding
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.event.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        // Smaller font
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2), // Reduced spacing
                    SizedBox(
                      height: (theme.textTheme.bodySmall?.fontSize ?? 12) * 1.5 * 2,
                      child: Text(
                        widget.event.description,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(),
                          height: 1.5,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatDateTime(widget.event.startTime),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(),
                      ),
                    ),
                    const SizedBox(height: 4), // Reduced spacing
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 12, // Smaller avatar
                          child: ClipOval(
                            child: CachedNetworkImage(
                              imageUrl: widget.event.creator?.profilePicUrl ?? '',
                              fit: BoxFit.cover,
                              errorWidget: (_, __, ___) => Icon(
                                Icons.person,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4), // Reduced spacing
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Hosted by:',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color:
                                      theme.colorScheme.onSurface.withValues(),
                                ),
                              ),
                              Text(
                                widget.event.creator?.username ?? 'Unknown',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  // Smaller font
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          iconSize: 20, // Smaller icon
                          icon: Icon(
                            _isReminded
                                ? Icons.notifications_active
                                : Icons.notifications_none,
                            color:
                                _isReminded ? theme.colorScheme.primary : null,
                          ),
                          onPressed: () {
                            setState(() => _isReminded = !_isReminded);
                            widget.onToggleReminder();
                          },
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
