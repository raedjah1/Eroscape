import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class BreakReminderBottomSheet extends StatelessWidget {
  final int watchingHours;
  final VoidCallback onDisableReminder;

  const BreakReminderBottomSheet({
    super.key,
    required this.watchingHours,
    required this.onDisableReminder,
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
          SvgPicture.asset(
            'assets/icons/clock_outlined.svg',
            color: theme.colorScheme.onSurface,
            width: 84,
            height: 84,
          ),
          const SizedBox(height: 16),
          Text(
            'You\'ve been watching for $watchingHours hours.',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface,
              fontFamily: 'GilroyRegular',
            ),
          ),
          const SizedBox(height: 24),
          _buildDisableButton(theme),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeData theme) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          'Why don\'t you take a break?',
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

  Widget _buildDisableButton(ThemeData theme) {
    return InkWell(
      onTap: onDisableReminder,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: theme.colorScheme.onSurface.withOpacity(0.2)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          'Disable Break Reminder',
          textAlign: TextAlign.center,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.8),
            fontSize: 16,
            fontFamily: 'GilroyMedium',
          ),
        ),
      ),
    );
  }
}