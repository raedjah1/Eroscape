import 'package:flutter/material.dart';

class ButtonsBottomSheet extends StatelessWidget {
  final String title;
  final String primaryButtonText;
  final String secondaryButtonText;
  final VoidCallback onPrimaryButtonTap;
  final VoidCallback onSecondaryButtonTap;
  final Color? primaryButtonColor;
  final Color? secondaryButtonColor;
  final Color? primaryTextColor;
  final Color? secondaryTextColor;

  const ButtonsBottomSheet({
    super.key,
    this.title = 'Actions',
    required this.primaryButtonText,
    required this.secondaryButtonText,
    required this.onPrimaryButtonTap,
    required this.onSecondaryButtonTap,
    this.primaryButtonColor,
    this.secondaryButtonColor,
    this.primaryTextColor,
    this.secondaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHeader(context, theme),
          _buildButton(
            context: context,
            text: primaryButtonText,
            onTap: onPrimaryButtonTap,
            textColor: primaryTextColor ?? theme.colorScheme.onPrimary,
            borderColor: (primaryButtonColor ?? theme.colorScheme.primary).withOpacity(0.2),
            backgroundColor: primaryButtonColor ?? theme.colorScheme.primary,
            theme: theme,
          ),
          _buildButton(
            context: context,
            text: secondaryButtonText,
            onTap: onSecondaryButtonTap,
            textColor: secondaryTextColor ?? theme.colorScheme.error,
            borderColor: (secondaryButtonColor ?? theme.colorScheme.error).withOpacity(0.2),
            backgroundColor: Colors.transparent,
            theme: theme,
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.center,
            child: Text(
              title,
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
      ),
    );
  }

  Widget _buildButton({
    required BuildContext context,
    required String text,
    required VoidCallback onTap,
    required Color textColor,
    required Color borderColor,
    required Color backgroundColor,
    required ThemeData theme,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16.0),
          decoration: BoxDecoration(
            border: Border.all(color: borderColor),
            borderRadius: BorderRadius.circular(8),
            color: backgroundColor,
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: textColor,
              fontFamily: 'GilroyMedium',
            ),
          ),
        ),
      ),
    );
  }
}
