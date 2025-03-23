import 'package:flutter/material.dart';
import 'package:numeral/numeral.dart';
import 'package:pov/models/event.dart';
import 'package:pov/screens/spectator_screens/event_detail_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:provider/provider.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';
import 'package:characters/characters.dart';

class EventCard extends StatefulWidget {
  final Event event;
  final VoidCallback? onTap;
  final double width;

  const EventCard({
    Key? key,
    required this.event,
    this.onTap,
    this.width = 250, // Reduced width for better horizontal scrolling
  }) : super(key: key);

  @override
  _EventCardState createState() => _EventCardState();
}

class _EventCardState extends State<EventCard> {
  bool _isReminded = false;
  bool _isLoading = false;
  late APIIntegrationService _apiService;

  @override
  void initState() {
    super.initState();
    _isReminded = widget.event.isInRemindMeList;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Get API service from provider
    _apiService = Provider.of<APIIntegrationService>(context, listen: false);
  }

  String _formatDateTime(DateTime dateTime) {
    // Convert UTC time to local time
    final localDateTime = dateTime.toLocal();
    
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final date = DateTime(localDateTime.year, localDateTime.month, localDateTime.day);

    String dateText;
    if (date == today) {
      dateText = 'Today';
    } else if (date == tomorrow) {
      dateText = 'Tomorrow';
    } else {
      dateText = '${localDateTime.month}/${localDateTime.day}/${localDateTime.year}';
    }

    final hour = localDateTime.hour > 12 ? localDateTime.hour - 12 : localDateTime.hour;
    final minute = localDateTime.minute.toString().padLeft(2, '0');
    final period = localDateTime.hour >= 12 ? 'PM' : 'AM';

    return '$dateText · ${hour == 0 ? 12 : hour}:$minute $period';
  }

  Future<void> _toggleReminder() async {
    // Store the previous state
    final previousState = _isReminded;
    
    // Update local state immediately for responsive UI
    setState(() {
      _isLoading = true;
      _isReminded = !_isReminded;
    });
    
    try {
      // Perform the toggle operation using the API service
      final response = await _apiService.eventService.addOrRemoveFromRemindMe(widget.event.pk);
      final success = response['error'] != true;
      
      if (mounted) {
        if (success) {
          // Update the event's internal state
          widget.event.isInRemindMeList = _isReminded;
          
          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: Theme.of(context).colorScheme.primary,
              content: Text(
                _isReminded ? 'Reminder set successfully' : 'Reminder removed',
                style: TextStyle(color: Theme.of(context).colorScheme.onPrimary),
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        } else {
          // Operation failed
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: Theme.of(context).colorScheme.error,
              content: Text(
                'Failed to update reminder',
                style: TextStyle(color: Theme.of(context).colorScheme.onError),
              ),
            ),
          );
          
          // Revert to previous state
          setState(() {
            _isReminded = previousState;
          });
        }
      }
    } catch (e) {
      // If exception was thrown, revert to previous state
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Theme.of(context).colorScheme.error,
            content: Text(
              'Error: ${e.toString()}',
              style: TextStyle(color: Theme.of(context).colorScheme.onError),
            ),
          ),
        );
        
        // Revert to previous state
        setState(() {
          _isReminded = previousState;
        });
      }
    } finally {
      // Ensure loading state is cleared
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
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
          onTap: widget.onTap ?? () {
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
                      top: 8, // Increased position
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4), // Increased padding
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius:
                              BorderRadius.circular(4), // Increased radius
                        ),
                        child: const Text(
                          'LIVE',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12, // Increased font size
                            fontWeight: FontWeight.bold,
                            fontFamilyFallback: [
                              'Apple Color Emoji',
                              'Segoe UI Emoji',
                              'Noto Color Emoji',
                              'Android Emoji',
                              'EmojiSymbols'
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (widget.event.remindMeCount != null && widget.event.remindMeCount! > 0)
                    Positioned(
                      top: 8, // Increased position
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), // Increased padding
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(4), // Increased radius
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.people,
                              size: 14, // Increased icon size
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                            const SizedBox(width: 4), // Increased spacing
                            Text(
                              '${widget.event.remindMeCount?.numeral()}',
                              style: TextStyle(
                                color: theme.colorScheme.onPrimaryContainer,
                                fontSize: 12, // Increased font size
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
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
                        fontFamilyFallback: [
                          'Apple Color Emoji',
                          'Segoe UI Emoji',
                          'Noto Color Emoji',
                          'Android Emoji',
                          'EmojiSymbols'
                        ],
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
                          fontFamilyFallback: [
                            'Apple Color Emoji',
                            'Segoe UI Emoji',
                            'Noto Color Emoji',
                            'Android Emoji',
                            'EmojiSymbols'
                          ],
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
                        fontFamilyFallback: [
                          'Apple Color Emoji',
                          'Segoe UI Emoji',
                          'Noto Color Emoji',
                          'Android Emoji',
                          'EmojiSymbols'
                        ],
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
                              LocalizedText(
                                AppStrings.hostedBy,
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
                                  fontFamilyFallback: [
                                    'Apple Color Emoji',
                                    'Segoe UI Emoji',
                                    'Noto Color Emoji',
                                    'Android Emoji',
                                    'EmojiSymbols'
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          iconSize: 20, // Smaller icon
                          icon: _isLoading 
                              ? SizedBox(
                                  height: 16,
                                  width: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      theme.colorScheme.primary,
                                    ),
                                  ),
                                )
                              : Icon(
                                  _isReminded
                                      ? Icons.notifications_active
                                      : Icons.notifications_none,
                                  color:
                                      _isReminded ? theme.colorScheme.primary : null,
                                ),
                          onPressed: _isLoading ? null : _toggleReminder,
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
