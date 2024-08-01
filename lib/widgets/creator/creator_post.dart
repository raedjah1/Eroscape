import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_svg/svg.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:readmore/readmore.dart';
import 'package:pov/models/visions.dart';

class CreatorPost extends StatelessWidget {
  final Vision vision;
  final VoidCallback onSubscribe;
  final VoidCallback onTap;

  const CreatorPost({
    super.key,
    required this.vision,
    required this.onSubscribe,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: vision.isLocked ? null : onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: theme.shadowColor.withOpacity(0.2),
              blurRadius: 4,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(theme),
            _buildContent(theme),
            _buildImage(theme),
            _buildActions(theme),
            if (vision.isLocked) _buildSubscribeButton(theme),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          CircleAvatar(
            backgroundImage:
                CachedNetworkImageProvider(vision.creator?.profilePicUrl ?? ''),
            radius: 24,
            backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vision.creator?.username ?? '',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                Text(
                  'FEB 19',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.more_horiz,
              color: theme.colorScheme.onSurface.withOpacity(0.6)),
        ],
      ),
    );
  }

  Widget _buildContent(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            vision.title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontFamily: AppFonts.gilroyBold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          ReadMoreText(
            vision.description,
            trimLines: 2,
            colorClickableText: theme.colorScheme.primary,
            trimMode: TrimMode.Line,
            trimCollapsedText: 'See more',
            trimExpandedText: ' See less',
            style: theme.textTheme.bodyLarge?.copyWith(
              fontFamily: 'GilroyRegular',
              color: theme.colorScheme.onSurface,
            ),
            moreStyle: TextStyle(
              fontFamily: 'GilroyBold',
              fontSize: 14,
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImage(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          alignment: Alignment.center,
          children: [
            CachedNetworkImage(
              imageUrl: vision.thumbnail,
              fit: BoxFit.cover,
              width: double.infinity,
              height: 200,
            ),
            if (vision.isLocked)
              Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface.withOpacity(0.5),
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(8),
                child: Icon(Icons.lock,
                    color: theme.colorScheme.onSurface, size: 24),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActions(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _buildActionButton(
              'assets/icons/heart.svg', theme.colorScheme.onSurface),
          const SizedBox(width: 16),
          _buildActionButton(
              'assets/icons/comment.svg', theme.colorScheme.onSurface),
          const SizedBox(width: 16),
          _buildActionButton(
              'assets/icons/share.svg', theme.colorScheme.onSurface),
        ],
      ),
    );
  }

  Widget _buildActionButton(String iconAssetPath, Color color) {
    return SvgPicture.asset(
      iconAssetPath,
      color: color,
      width: 24,
      height: 24,
    );
  }

  Widget _buildSubscribeButton(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      height: 84,
      child: ElevatedButton(
        onPressed: onSubscribe,
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.colorScheme.primary,
          foregroundColor: theme.colorScheme.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
        child: Center(
          child: Text(
            'SUBSCRIBE TO SEE USER POST',
            style: theme.textTheme.labelLarge?.copyWith(
                fontFamily: 'GilroySemibold',
                fontSize: 16,
                color: Colors.white),
          ),
        ),
      ),
    );
  }
}
