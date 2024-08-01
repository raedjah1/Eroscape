import 'package:flutter/material.dart';
import 'package:pov/models/poll.dart';
import 'package:pov/themes/app_fonts.dart';

class PollResultsDialog extends StatelessWidget {
  final Poll poll;
  final String timeRemaining;
  final VoidCallback onClose;

  const PollResultsDialog({
    super.key,
    required this.poll,
    required this.timeRemaining,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.zero,
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(context, theme),
            const SizedBox(height: 16),
            ...poll.items.map((item) => _buildPollItem(context, item, theme)),
            const SizedBox(height: 16),
            _buildCloseButton(context, theme),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Poll Results • $timeRemaining',
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.onSurface,
          ),
        ),
        IconButton(
          icon: Icon(Icons.close, color: theme.colorScheme.onSurface),
          onPressed: onClose,
        ),
      ],
    );
  }

  Widget _buildPollItem(BuildContext context, PollItem item, ThemeData theme) {
    Color itemColor =
        item.selected ? theme.colorScheme.primary : theme.colorScheme.secondary;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          children: [
            LinearProgressIndicator(
              value: item.percentage / 100,
              backgroundColor: theme.colorScheme.surface.withOpacity(0.12),
              valueColor: AlwaysStoppedAnimation<Color>(itemColor),
              minHeight: 48,
            ),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        item.text,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontFamily: AppFonts.gilroyMedium,
                          color: theme.colorScheme.onSurface,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${item.percentage.toStringAsFixed(0)}%',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontFamily: AppFonts.gilroyBold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCloseButton(BuildContext context, ThemeData theme) {
    return ElevatedButton(
      onPressed: onClose,
      style: ElevatedButton.styleFrom(
        backgroundColor: theme.colorScheme.error,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        minimumSize: const Size.fromHeight(48),
      ),
      child: Text(
        'Close Poll',
        style: theme.textTheme.titleMedium?.copyWith(
          fontFamily: AppFonts.gilroyMedium,
          color: Colors.white,
        ),
      ),
    );
  }
}