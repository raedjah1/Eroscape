import 'package:flutter/material.dart';
import 'package:pov/models/poll.dart';
import 'package:pov/themes/constants.dart';

class PollResultsDialog extends StatelessWidget {
  final Poll poll;
  final String duration;
  final VoidCallback onClose;

  const PollResultsDialog({
    Key? key,
    required this.poll,
    required this.duration,
    required this.onClose,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.zero,
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(context),
            const SizedBox(height: 16),
            ...poll.items.map((item) => _buildPollItem(context, item)),
            const SizedBox(height: 16),
            _buildCloseButton(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Poll Results • $duration',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontFamily: 'GilroySemiBold',
            color: Colors.white,
          ),
        ),
        IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: onClose,
        ),
      ],
    );
  }

  Widget _buildPollItem(BuildContext context, PollItem item) {
    Color itemColor = item.text == 'Meet the Grahams by Kendrick'
        ? primaryColorLight
        : Colors.grey[700]!;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          children: [
            LinearProgressIndicator(
              value: item.percentage / 100,
              backgroundColor: Colors.grey[800],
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
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontFamily: 'GilroyMedium',
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${item.percentage.toStringAsFixed(0)}%',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontFamily: 'GilroyBold',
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
    );
  }

  Widget _buildCloseButton(BuildContext context) {
    return ElevatedButton(
      onPressed: onClose,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.grey[600],
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: const Text(
        'Close Poll',
        style: TextStyle(fontFamily: 'GilroyMedium'),
      ),
    );
  }
}