import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pov/models/tip.dart';
import 'package:pov/themes/app_fonts.dart';

class PastTipCard extends StatelessWidget {
  final Tip tip;

  const PastTipCard({super.key, required this.tip});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat('yyyy/MM/dd h:mm a');
    final formattedDate = dateFormat.format(tip.comment!.createdAt);

    return Card(
      color: theme.colorScheme.surface,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundImage: CachedNetworkImageProvider(tip.creator.profilePicUrl ?? ''),
              backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          tip.creator.username ?? '',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.onSurface
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (tip.creator.isVerified)
                        Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Icon(Icons.verified, color: theme.colorScheme.primary, size: 16),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Sent \$${tip.amount.toStringAsFixed(2)} tip · $formattedDate',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontFamily: AppFonts.gilroySemiBold,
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