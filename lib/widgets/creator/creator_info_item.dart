import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:numeral/numeral.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/themes/app_fonts.dart';

class CreatorInfoItem extends StatelessWidget {
  final Creator creator;
  final bool isHost;

  const CreatorInfoItem({
    Key? key,
    required this.creator,
    this.isHost = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 24,
          backgroundImage: NetworkImage(creator.profilePicUrl ?? ''),
          backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  creator.username ?? '',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontFamily: AppFonts.gilroyBold,
                  ),
                ),
                const SizedBox(width: 4),
                if (creator.isVerified)
                  Icon(Icons.verified,
                      color: theme.colorScheme.primary, size: 16),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SvgPicture.asset(
                  'assets/icons/user.svg',
                  color: theme.colorScheme.onSurface,
                  width: 16,
                  height: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  '${creator.subscribers.numeral()} Subscriber${creator.subscribers != 1 ? 's' : ''}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
