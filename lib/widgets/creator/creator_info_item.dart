/// A sub-widget for displaying the creator info of a vision block.
/// This widget includes the creator's profile picture, username,
/// and subscriber count, and handles navigation to the profile screen.
library;
//Displays: Creator's profile picture, username, verification status, and subscriber count.
// Uses: Theme data for styling, and SVG for the user icon.
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:numeral/numeral.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:pov/utils/image_utils.dart';

class CreatorInfoItem extends StatelessWidget {
  final Creator creator;
  final bool isHost;

  const CreatorInfoItem({
    super.key,
    required this.creator,
    this.isHost = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: () {
            // if (!isHost) {
            //   Navigator.push(context, MaterialPageRoute(
            //     builder: (_) => ProfileScreen(creator: creator),
            //   ));
            // }
          },
          child: ImageUtils.buildProfileAvatar(
            profilePicUrl: creator.profilePicUrl,
            radius: 16,
            backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      creator.username ?? '',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontFamily: AppFonts.gilroyBold,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4),
                  if (creator.isVerified)
                    Icon(Icons.verified,
                        color: theme.colorScheme.primary, size: 14),
                ],
              ),
              const SizedBox(height: 2),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SvgPicture.asset(
                    'assets/icons/user.svg',
                    color: theme.colorScheme.onSurface,
                    width: 12,
                    height: 12,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      '${creator.subscribers.numeral()} Subscriber${creator.subscribers != 1 ? 's' : ''}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
