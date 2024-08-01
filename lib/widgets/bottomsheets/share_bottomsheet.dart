import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ShareBottomSheet extends StatelessWidget {
  final VoidCallback onInstagramShare;
  final VoidCallback onTikTokShare;
  final VoidCallback onTwitterShare;
  final VoidCallback onOtherShare;

  const ShareBottomSheet({
    super.key,
    required this.onInstagramShare,
    required this.onTikTokShare,
    required this.onTwitterShare,
    required this.onOtherShare,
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
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildShareOption('Instagram', 'assets/icons/instagram.svg', onInstagramShare, theme),
              _buildShareOption('TikTok', 'assets/icons/tiktok.svg', onTikTokShare, theme),
              _buildShareOption('Twitter', 'assets/icons/twitterx.svg', onTwitterShare, theme),
              _buildShareOption('Other', 'assets/icons/options_horizontal.svg', onOtherShare, theme),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeData theme) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Align(
          alignment: Alignment.center,
          child: Text(
            'Share',
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.onSurface,
              fontFamily: 'GilroyBold',
            ),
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

  Widget _buildShareOption(String label, String iconPath, VoidCallback onTap, ThemeData theme) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: theme.colorScheme.onSurface, width: 1),
            ),
            child: Center(
              child: SvgPicture.asset(
                iconPath,
                color: theme.colorScheme.onSurface,
                width: 32,
                height: 32,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface,
              fontSize: 14,
              fontFamily: 'GilroyMedium',
            ),
          ),
        ],
      ),
    );
  }
}
