import 'package:flutter/material.dart';

class CreatorAppBar extends StatelessWidget implements PreferredSizeWidget {
  @override
  final Size preferredSize;

  const CreatorAppBar({Key? key})
      : preferredSize = const Size.fromHeight(56.0),
        super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AppBar(
      backgroundColor: Colors.transparent, // Minimalist transparent background
      elevation: 0, // No shadow to keep it clean
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        color: colorScheme.onSurface,
        onPressed: () {
          Navigator.of(context).pop();
        },
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.notifications),
          color: colorScheme.onSurface,
          onPressed: () {
            // Handle notifications
          },
        ),
      ],
    );
  }
}
