import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pov/models/creator.dart';

class CreatorWidget extends StatelessWidget {
  final Creator creator;
  final bool isDetailed;

  const CreatorWidget({
    super.key,
    required this.creator,
    this.isDetailed = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: isDetailed ? 24 : 16,
          backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
          child: _buildProfileAvatar(creator.profilePicUrl),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  creator.username ?? '',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 4),
                if (creator.isVerified)
                  Icon(Icons.verified, color: theme.colorScheme.primary, size: 16),
              ],
            ),
            if (isDetailed) ...[
              const SizedBox(height: 4),
              Text(
                creator.bio ?? '',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
  
  Widget _buildProfileAvatar(String? profilePicUrl) {
    if (profilePicUrl == null || profilePicUrl.isEmpty) {
      return Icon(
        Icons.person,
        color: Colors.white70,
        size: isDetailed ? 24 : 16,
      );
    }
    
    return ClipOval(
      child: CachedNetworkImage(
        imageUrl: profilePicUrl,
        fit: BoxFit.cover,
        width: isDetailed ? 48 : 32,
        height: isDetailed ? 48 : 32,
        errorWidget: (context, url, error) => Icon(
          Icons.person,
          color: Colors.white70,
          size: isDetailed ? 24 : 16,
        ),
        placeholder: (context, url) => Center(
          child: SizedBox(
            width: isDetailed ? 24 : 16,
            height: isDetailed ? 24 : 16,
            child: const CircularProgressIndicator(
              strokeWidth: 2.0,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white70),
            ),
          ),
        ),
      ),
    );
  }
}
