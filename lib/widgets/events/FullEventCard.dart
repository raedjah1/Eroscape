import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pov/models/event.dart';
import 'package:pov/screens/spectator_screens/event_detail_screen.dart';

class FullEventCard extends StatefulWidget {
  final Event event;
  final VoidCallback onTap;
  final VoidCallback onToggleReminder;

  const FullEventCard({
    super.key,
    required this.event,
    required this.onTap,
    required this.onToggleReminder,
  });

  @override
  _FullEventCardState createState() => _FullEventCardState();
}

class _FullEventCardState extends State<FullEventCard> {
  bool _isReminded = false;

  @override
  void initState() {
    super.initState();
    _isReminded = widget.event.isInRemindMeList;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 4, // Subtle elevation for depth
      color: colorScheme.surface.withOpacity(0.9),
      shape: RoundedRectangleBorder(
        borderRadius:
            BorderRadius.circular(20), // Rounded corners for a modern look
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
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail Section
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  children: [
                    Image.network(
                      widget.event.thumbnail ?? '',
                      fit: BoxFit.cover, // Ensures image fits well
                      loadingBuilder: (_, child, progress) {
                        if (progress == null) return child;
                        return Center(child: CircularProgressIndicator());
                      },
                      errorBuilder: (_, __, ___) => Container(
                        color: colorScheme.surfaceContainerHighest,
                        child: Icon(Icons.event,
                            size: 40, color: colorScheme.onSurfaceVariant),
                      ),
                    ),
                    // Live Badge
                    if (widget.event.vision?.live == true)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'LIVE',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            // Content Section
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Event Time
                  Text(
                    DateFormat('MMM d, h:mm a').format(widget.event.startTime),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Event Title
                  Text(
                    widget.event.title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  // Event Description
                  Text(
                    widget.event.description,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurface.withOpacity(0.7),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 16),
                  // Hosted by Section
                  Row(
                    children: [
                      Text(
                        'Hosted By:',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Creator Avatar
                      CircleAvatar(
                        radius: 16,
                        backgroundImage: NetworkImage(
                          widget.event.creator?.profilePicUrl ?? '',
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Creator Info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Creator's Name (with verified badge if applicable)
                            Row(
                              children: [
                                Text(
                                  widget.event.creator?.username ?? 'Unknown',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                                if (widget.event.creator?.isVerified == true)
                                  Icon(
                                    Icons.check_circle,
                                    color: colorScheme.primary,
                                    size: 16.0,
                                  ),
                              ],
                            ),
                            // Creator's Subscriber Count
                            Text(
                              '${widget.event.creator?.subscribers ?? 0} Subscribers',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurface.withOpacity(0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Reminder Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isReminded
                            ? colorScheme.primary
                            : colorScheme.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(12), // Softer button edges
                        ),
                        elevation: 0, // Removed shadow for a cleaner look
                      ),
                      onPressed: () {
                        setState(() => _isReminded = !_isReminded);
                        widget.onToggleReminder();
                      },
                      child: Text(
                        _isReminded ? 'Reminded' : 'Remind Me',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
