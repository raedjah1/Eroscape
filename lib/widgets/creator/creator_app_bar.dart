import 'package:flutter/material.dart';

class CreatorAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget? notificationIcon;

  const CreatorAppBar({
    super.key,
    this.notificationIcon,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      elevation: 0,
      actions: [
        if (notificationIcon != null) 
          Container(
            padding: const EdgeInsets.only(right: 8),
            child: notificationIcon!,
          ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
