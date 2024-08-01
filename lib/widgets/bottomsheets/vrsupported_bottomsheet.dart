import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class VRSupportedBottomSheet extends StatelessWidget {
  final VoidCallback onConnectVR;
  final VoidCallback onView180360;

  const VRSupportedBottomSheet({
    super.key,
    required this.onConnectVR,
    required this.onView180360,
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
          _buildCloseButton(context, theme),
          SvgPicture.asset(
            'assets/icons/vr_headset.svg',
            color: theme.colorScheme.onSurface,
            width: 96,
            height: 96,
          ),
          const SizedBox(height: 16),
          Text(
            'VR SUPPORTED POV',
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.onSurface,
              fontFamily: 'GilroyBold',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Do you want to play this POV in VR?',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 36),
          Row(
            children: [
              Expanded(
                child: _buildButton(
                  text: 'CONNECT VR',
                  onPressed: onConnectVR,
                  backgroundColor: theme.colorScheme.primary,
                  theme: theme,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildButton(
                  text: 'View 180°/360°',
                  onPressed: onView180360,
                  backgroundColor: theme.colorScheme.secondary,
                  theme: theme,
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildCloseButton(BuildContext context, ThemeData theme) {
    return Align(
      alignment: Alignment.topRight,
      child: IconButton(
        icon: Icon(Icons.close, color: theme.colorScheme.onSurface),
        onPressed: () => Navigator.of(context).pop(),
      ),
    );
  }

  Widget _buildButton({
    required String text,
    required VoidCallback onPressed,
    required Color backgroundColor,
    required ThemeData theme,
  }) {
    return InkWell(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onPrimary,
            fontFamily: 'GilroyBold',
          ),
        ),
      ),
    );
  }
}
