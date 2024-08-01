import 'package:flutter/material.dart';
import 'package:pov/models/user_badge.dart';
import 'package:pov/themes/app_fonts.dart';

class BadgeItem extends StatelessWidget {
  final UserBadge badge;
  final double size;

  const BadgeItem({
    super.key,
    required this.badge,
    this.size = 80.0,
  });

  void _showTooltip(BuildContext context) {
    final overlay = Overlay.of(context);
    final renderBox = context.findRenderObject() as RenderBox;
    final offset = renderBox.localToGlobal(Offset.zero);

    OverlayEntry? entry;
    entry = OverlayEntry(
      builder: (context) => Positioned(
        left: offset.dx,
        top: offset.dy + size + 10,
        child: Material(
          elevation: 4.0,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(8),
            constraints: const BoxConstraints(maxWidth: 200),
            child: Text(
              badge.description,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);

    Future.delayed(const Duration(seconds: 2), () {
      entry?.remove();
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showTooltip(context),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              CircleAvatar(
                radius: size / 2,
                backgroundImage: AssetImage(badge.imageUrl),
              ),
              if (badge.isLocked)
                CircleAvatar(
                  radius: size / 2,
                  backgroundColor: Colors.black.withOpacity(0.5),
                  child: Icon(
                    Icons.lock,
                    color: Colors.white,
                    size: size * 0.4,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            badge.name,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontFamily: AppFonts.gilroySemiBold
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
