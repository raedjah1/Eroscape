import 'package:flutter/material.dart';
import 'package:pov/models/event.dart';
import 'package:pov/widgets/creator/creator_info_item.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/EventProvider.dart';
import 'package:cached_network_image/cached_network_image.dart';

class EventDetailScreen extends StatefulWidget {
  final Event event;

  const EventDetailScreen({
    Key? key,
    required this.event,
  }) : super(key: key);

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  late bool _isReminded;

  @override
  void initState() {
    super.initState();
    _isReminded = widget.event.isInRemindMeList;
  }

  void _toggleReminder() async {
    final eventProvider = Provider.of<EventProvider>(context, listen: false);
    await eventProvider.toggleReminder(widget.event, 0);
    setState(() {
      _isReminded = !_isReminded;
    });
  }

  void _joinEvent() async {
    if (widget.event.vision?.live == true) {
      final eventProvider = Provider.of<EventProvider>(context, listen: false);
      final success = await eventProvider.joinEvent(widget.event.pk);
      
      if (success && mounted) {
        // Navigate to live stream view or handle successful join
        // Navigator.push(
        //   context,
        //   MaterialPageRoute(
        //     builder: (context) => WatchVisionScreen(vision: widget.event.vision!),
        //   ),
        // );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to join event')),
          );
        }
      }
    }
  }

  Widget _buildThumbnailImage() {
    final theme = Theme.of(context);
    
    if (widget.event.thumbnail == null || widget.event.thumbnail!.isEmpty) {
      return Container(
        color: theme.colorScheme.surfaceVariant,
        child: Center(
          child: Icon(
            Icons.event,
            size: 64,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return CachedNetworkImage(
      imageUrl: widget.event.thumbnail!,
      fit: BoxFit.cover,
      placeholder: (context, url) => Container(
        color: theme.colorScheme.surfaceVariant,
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      ),
      errorWidget: (context, url, error) => Container(
        color: theme.colorScheme.surfaceVariant,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 48,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 8),
              Text(
                'Image not available',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLive = widget.event.vision?.live ?? false;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  _buildThumbnailImage(),
                  // Move VR Available badge to bottom
                  Positioned(
                    bottom: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.vrpano,
                            size: 16,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'VR Available',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.event.title,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.event.description,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Hosted By:',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (widget.event.creator != null)
                    CreatorInfoItem(
                      creator: widget.event.creator!,
                      isHost: true,
                    ),
                  const SizedBox(height: 16),
                  Text(
                    'Guests:',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (widget.event.creator != null)
                    Row(
                      children: [
                        CreatorInfoItem(
                          creator: widget.event.creator!,
                        ),
                      ],
                    ),
                  const SizedBox(height: 16),
                  // Remind Me button moved here
                  if (!isLive) // Only show if not live
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _toggleReminder,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: Text(_isReminded ? 'Reminded' : 'Remind Me'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: isLive ? Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          border: Border(
            top: BorderSide(
              color: theme.dividerColor,
              width: 0.5,
            ),
          ),
        ),
        child: SafeArea(
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _joinEvent,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: theme.colorScheme.primary,
              ),
              child: const Text('Join'),
            ),
          ),
        ),
      ) : null, // No bottom bar if not live
    );
  }
}
