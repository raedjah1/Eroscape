import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bounceable/flutter_bounceable.dart';
import 'package:flutter_svg/flutter_svg.dart';

class CreatorBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTabSelected;
  final VoidCallback onActionPressed;

  const CreatorBottomNavBar({
    Key? key,
    required this.currentIndex,
    required this.onTabSelected,
    required this.onActionPressed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          height: 128, // Consistent height with BottomNavBar
          decoration: BoxDecoration(
            color: theme.colorScheme.surface.withOpacity(0.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(
                    context,
                    index: 0,
                    svgIcon: 'assets/icons/creator/nav_dashboard.svg',
                    label: "Dashboard",
                  ),
                  _buildNavItem(
                    context,
                    index: 1,
                    svgIcon: 'assets/icons/creator/nav_analytics.svg',
                    label: "Analytics",
                  ),
                  const SizedBox(width: 56), // Space for the center button
                  _buildNavItem(
                    context,
                    index: 2,
                    svgIcon: 'assets/icons/creator/nav_video_library.svg',
                    label: "My POVs",
                  ),
                  _buildNavItem(
                    context,
                    index: 3,
                    svgIcon: 'assets/icons/nav_calendar.svg',
                    label: "My Calendar",
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 15,
          child: Bounceable(
            scaleFactor: 0.7,
            onTap: onActionPressed,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: SvgPicture.asset(
                  'assets/icons/creator/nav_video_add.svg',
                  color: Colors.white,
                  width: 28,
                  height: 28,
                ),
              ),
            ),
          )
              .animate(
            onPlay: (controller) => controller.repeat(period: 5000.ms),
          )
              .scale(
            duration: 300.ms,
            curve: Curves.easeInOut,
            begin: const Offset(1, 1),
            end: const Offset(1.1, 1.1),
          )
              .then()
              .scale(
            duration: 300.ms,
            curve: Curves.easeInOut,
            begin: const Offset(1.1, 1.1),
            end: const Offset(1, 1),
          ),
        ),
      ],
    );
  }

  Widget _buildNavItem(
      BuildContext context, {
        required int index,
        IconData? icon,
        String? svgIcon,
        required String label,
      }) {
    final theme = Theme.of(context);
    final isSelected = currentIndex == index;

    return GestureDetector(
      onTap: () => onTabSelected(index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null)
            Icon(
              icon,
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface.withOpacity(0.6),
              size: isSelected ? 28 : 24, // Consistent icon size with BottomNavBar
            ),
          if (svgIcon != null)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: isSelected ? 28 : 24, // Consistent SVG icon size with BottomNavBar
              child: SvgPicture.asset(
                svgIcon,
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurface.withOpacity(0.6),
                fit: BoxFit.contain,
              ),
            ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface.withOpacity(0.6),
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              fontSize: isSelected ? 14 : 12,
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            margin: const EdgeInsets.only(top: 4),
            height: isSelected ? 4 : 0,
            width: isSelected ? 4 : 0,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}
