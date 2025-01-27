import 'package:flutter/material.dart';
import 'package:pov/widgets/events/EventCard.dart';
import 'package:pov/widgets/events/ShimmerEventCard.dart';
import 'package:pov/widgets/visions/VisionCard.dart';
import 'package:pov/widgets/visions/ShimmerVisionCard.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/models/event.dart';

class TrendingWidget extends StatelessWidget {
  final String selectedTab;
  final List<String> trendingItems;
  final List<Vision>? trendingVisions;
  final List<Event>? trendingEvents;
  final Function(String) onItemSelected;
  final bool isLoading;
  final Function(Event)? onEventSelected;
  final Function(Vision)? onVisionSelected;

  const TrendingWidget({
    super.key,
    required this.selectedTab,
    required this.trendingItems,
    required this.onItemSelected,
    this.trendingVisions,
    this.trendingEvents,
    this.isLoading = false,
    this.onEventSelected,
    this.onVisionSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.onSurface.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Icon(
                  Icons.trending_up,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Trending in $selectedTab',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          if (isLoading)
            Padding(
              padding: const EdgeInsets.all(16),
              child: ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 2,
                itemBuilder: (context, index) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: selectedTab == 'POVs'
                      ? const ShimmerVisionCard()
                      : const ShimmerEventCard(),
                ),
              ),
            )
          else if (selectedTab == 'POVs' && trendingVisions != null)
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: trendingVisions!.length.clamp(0, 3),
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: VisionCard(
                  vision: trendingVisions![index],
                  onPressed: () {
                    // Move selected vision to top of list
                    final selectedVision = trendingVisions![index];
                    trendingVisions!.removeAt(index);
                    trendingVisions!.insert(0, selectedVision);
                    onVisionSelected?.call(selectedVision);
                  },
                ),
              ),
            )
          else if (selectedTab == 'Events' && trendingEvents != null)
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: trendingEvents!.length.clamp(0, 3),
              itemBuilder: (context, index) => Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: EventCard(
                  event: trendingEvents![index],
                  onTap: () => onEventSelected?.call(trendingEvents![index]),
                  onToggleReminder: () {},
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: trendingItems.map((item) {
                  return ActionChip(
                    label: Text(
                      item,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.8),
                      ),
                    ),
                    avatar: Icon(
                      selectedTab == 'POVs'
                          ? Icons.tag
                          : selectedTab == 'Events'
                              ? Icons.event
                              : Icons.person,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    backgroundColor: theme.colorScheme.surface,
                    side: BorderSide(
                      color: theme.colorScheme.outline.withOpacity(0.2),
                    ),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    onPressed: () => onItemSelected(item),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}
