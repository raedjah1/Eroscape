import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/widgets/creator/creator_info_item.dart';

class SuggestedStreamsBottomSheet extends StatelessWidget {
  final List<Creator> suggestedStreams;
  final Function(Creator) onWatch;

  const SuggestedStreamsBottomSheet({
    super.key,
    required this.suggestedStreams,
    required this.onWatch,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHeader(context, theme),
          const SizedBox(height: 16),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: suggestedStreams.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                return _buildCreatorItem(suggestedStreams[index], theme);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeData theme) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          'Suggested Live Streams',
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.onSurface,
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(
            icon: Icon(Icons.close, color: theme.colorScheme.onSurface),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    );
  }

  Widget _buildCreatorItem(Creator creator, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.onSurface.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Expanded(
            child: CreatorInfoItem(creator: creator),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 96,
            child: ElevatedButton(
              onPressed: () => onWatch(creator),
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Watch',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: Colors.white
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}
