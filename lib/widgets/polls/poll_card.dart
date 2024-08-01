import 'package:flutter/material.dart';
import 'package:pov/models/poll.dart';
import 'package:pov/themes/constants.dart';

class PollCard extends StatelessWidget {
  final Poll poll;
  final Function(int) onVote;

  const PollCard({
    super.key,
    required this.poll,
    required this.onVote,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              poll.question,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontFamily: 'GilroySemiBold'
              ),
            ),
            const SizedBox(height: 16),
            ...poll.items.asMap().entries.map((entry) {
              int index = entry.key;
              PollItem item = entry.value;
              return GestureDetector(
                onTap: () => onVote(index),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Stack(
                    children: [
                      // Progress indicator as background
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: item.percentage / 100,
                          backgroundColor: Colors.grey[200],
                          valueColor: AlwaysStoppedAnimation<Color>(
                            item.percentage > 0 ? primaryColorLight : Colors.transparent
                          ),
                          minHeight: 48, // Adjust this value to change the height of the item
                        ),
                      ),
                      // Text overlay
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  item.text,
                                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    fontFamily: 'GilroyMedium',
                                    color: Colors.black87,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                '${item.percentage.toStringAsFixed(0)}%',
                                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  fontFamily: 'GilroyBold',
                                  color: Colors.black87,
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
            }),
            const SizedBox(height: 8),
            Text(
              '${poll.totalVotes} votes',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontFamily: 'GilroyRegular'
              ),
            ),
          ],
        ),
      ),
    );
  }
}