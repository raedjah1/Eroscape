import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/screens/creator_screens/creator_profile_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';

class CreatorCard extends StatefulWidget {
  final Creator creator;

  const CreatorCard({
    super.key,
    required this.creator,
  });

  @override
  State<CreatorCard> createState() => _CreatorCardState();
}

class _CreatorCardState extends State<CreatorCard> {
  String formatSubscribers(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}k';
    } else {
      return count.toString();
    }
  }

  void _navigateToProfile(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreatorProfileScreen(creator: widget.creator),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDarkMode = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: () => _navigateToProfile(context),
      child: SizedBox(
        width: 140, // Reduced width for more compact card
        child: Container(
          margin: const EdgeInsets.all(4.0), // Reduced margin
          decoration: BoxDecoration(
            color: theme.colorScheme.surface.withOpacity(0.8),
            borderRadius: BorderRadius.circular(12.0), // Smaller radius
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12.0),
            child: Stack(
              children: [
                CachedNetworkImage(
                  imageUrl: widget.creator.profilePicUrl ?? '',
                  height: 120.0, // Reduced height
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorWidget: (context, url, error) => Image.asset(
                    'assets/images/Creator.png',
                    height: 120.0,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                if (widget.creator.coverPicUrl != null)
                  Positioned(
                    top: 4.0, // Reduced position
                    right: 4.0,
                    child: Container(
                      padding: const EdgeInsets.all(4.0), // Reduced padding
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                      child: SvgPicture.asset(
                        'assets/icons/vr_headset.svg',
                        width: 16.0, // Reduced size
                        height: 16.0,
                        color: Colors.white,
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0), // Reduced padding
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.creator.username ?? 'Unknown Creator',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  // Smaller text
                                  fontWeight: FontWeight.bold,
                                  color: isDarkMode
                                      ? Colors.white
                                      : colorScheme.onSurface,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (widget.creator.isVerified)
                              Icon(
                                Icons.check_circle,
                                color: isDarkMode
                                    ? Colors.blueAccent
                                    : colorScheme.primary,
                                size: 14.0, // Smaller icon
                              ),
                          ],
                        ),
                        const SizedBox(height: 2.0), // Reduced spacing
                        Row(
                          children: [
                            Icon(Icons.person,
                                size: 12.0, // Smaller icon
                                color: isDarkMode
                                    ? Colors.white70
                                    : colorScheme.onSurface.withOpacity(0.7)),
                            const SizedBox(width: 2.0), // Reduced spacing
                            Text(
                              '${formatSubscribers(widget.creator.subscribers)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 10, // Smaller text
                                  color: isDarkMode
                                      ? Colors.white70
                                      : colorScheme.onSurface
                                          .withOpacity(0.7)),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4.0), // Reduced spacing
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: colorScheme.primary),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8.0), // Smaller radius
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 4), // Less padding
                              backgroundColor: widget.creator.isSubscribed
                                  ? colorScheme.primary
                                  : isDarkMode
                                      ? Colors.transparent
                                      : colorScheme.surface,
                            ),
                            onPressed: () => _navigateToProfile(context),
                            child: Text(
                              widget.creator.isSubscribed ? 'Subscribed' : 'Subscribe',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 10, // Smaller text
                                color: widget.creator.isSubscribed
                                    ? Colors.white
                                    : colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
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
      ),
    );
  }
}
