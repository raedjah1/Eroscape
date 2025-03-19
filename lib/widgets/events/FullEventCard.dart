import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pov/models/event.dart';
import 'package:pov/screens/spectator_screens/event_detail_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:pov/themes/constants.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:provider/provider.dart';
import 'package:characters/characters.dart';

class FullEventCard extends StatefulWidget {
  final Event event;
  final VoidCallback? onTap;

  const FullEventCard({
    super.key,
    required this.event,
    this.onTap,
  });

  @override
  _FullEventCardState createState() => _FullEventCardState();
}

class _FullEventCardState extends State<FullEventCard> {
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
    final colorScheme = theme.colorScheme;

    final thumbnailUrl = widget.event.thumbnail?.isNotEmpty == true
        ? widget.event.thumbnail!
        : defaultThumbnailUrl;

    return Card(
      elevation: 0,
      color: colorScheme.surface.withOpacity(0.8),
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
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
                      imageUrl: thumbnailUrl,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: theme.colorScheme.surfaceContainerHighest,
                      ),
                      errorWidget: (context, url, error) => CachedNetworkImage(
                        imageUrl: defaultThumbnailUrl,
                        fit: BoxFit.cover,
                        errorWidget: (context, url, error) => Container(
                          color: theme.colorScheme.surfaceContainerHighest,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.event,
                                size: 32,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'No thumbnail',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (widget.event.vision?.live == true)
                  Positioned(
                    top: 4,
                    right: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'LIVE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 14,
                        color: colorScheme.onSurface.withOpacity(0.7),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        DateFormat('MMM d, h:mm a')
                            .format(widget.event.startTime.toLocal()),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          color: colorScheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.event.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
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
                  const SizedBox(height: 4),
                  Text(
                    widget.event.description,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: colorScheme.onSurface.withOpacity(0.7),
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
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundImage: CachedNetworkImageProvider(
                          widget.event.creator?.profilePicUrl ?? '',
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.event.creator?.username ?? 'Unknown',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        iconSize: 20,
                        icon: _isLoading
                            ? SizedBox(
                                height: 16,
                                width: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    colorScheme.primary,
                                  ),
                                ),
                              )
                            : Icon(
                                _isReminded
                                    ? Icons.notifications_active
                                    : Icons.notifications_none,
                                color: _isReminded ? colorScheme.primary : null,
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
    );
  }
}
