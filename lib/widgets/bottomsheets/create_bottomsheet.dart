import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pov/screens/creator/upload_vision.dart';

class CreateBottomSheet extends StatelessWidget {
  final VoidCallback onCreateVision;
  final VoidCallback onCreateEvent;
  final VoidCallback onCreateInteractiveVision;
  final VoidCallback onCreateLive;
  final bool showAllOptions;

  const CreateBottomSheet({
    super.key,
    required this.onCreateVision,
    required this.onCreateEvent,
    required this.onCreateInteractiveVision,
    required this.onCreateLive,
    this.showAllOptions = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.only(top: 8, left: 8, bottom: 32, right: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHeader(context, theme),
          const SizedBox(height: 8),
          Text(
            showAllOptions ? 'What do you want to create?' : 'Choose vision type',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.6),
              fontFamily: 'GilroyRegular',
            ),
          ),
          const SizedBox(height: 24),
          _buildOption(
            icon: 'assets/icons/creator/create_vision_interactive.svg',
            label: 'Interactive Vision',
            onTap: onCreateInteractiveVision,
            theme: theme,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Container(
              height: 0.5,
              color: theme.colorScheme.onSurface.withOpacity(0.2),
            ),
          ),
          _buildOption(
            icon: 'assets/icons/creator/create_vision_glasses.svg',
            label: 'Vision',
            onTap: onCreateVision,
            theme: theme,
          ),
          if (showAllOptions) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Container(
                height: 0.5,
                color: theme.colorScheme.onSurface.withOpacity(0.2),
              ),
            ),
            _buildOption(
              icon: 'assets/icons/nav_highlights.svg',
              label: 'Highlight',
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CreatorUploadVisionScreen(
                      isHighlight: true,
                    ),
                  ),
                );
              },
              theme: theme,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Container(
                height: 0.5,
                color: theme.colorScheme.onSurface.withOpacity(0.2),
              ),
            ),
            _buildOption(
              icon: 'assets/icons/live.svg',
              label: 'Live',
              onTap: onCreateLive,
              theme: theme,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Container(
                height: 0.5,
                color: theme.colorScheme.onSurface.withOpacity(0.2),
              ),
            ),
            _buildOption(
              icon: 'assets/icons/creator/create_event_calendar.svg',
              label: 'Event',
              onTap: onCreateEvent,
              theme: theme,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeData theme) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          'CREATE',
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.onSurface,
            fontFamily: 'GilroyBold',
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

  Widget _buildOption({
    required String icon,
    required String label,
    required VoidCallback onTap,
    required ThemeData theme,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SvgPicture.asset(
                icon,
                colorFilter: ColorFilter.mode(theme.colorScheme.onSurface, BlendMode.srcIn),
                width: 32,
                height: 32,
              ),
              const SizedBox(width: 16),
              Text(
                label,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontFamily: 'GilroyLight',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}