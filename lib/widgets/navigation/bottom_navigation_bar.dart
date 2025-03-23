import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';

class BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTabSelected;

  const BottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      height: 80 + bottomPadding, // Base height + bottom padding
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withOpacity(0.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0),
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
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildNavItem(
                context,
                index: 0,
                icon: Icons.home,
                label: AppStrings.home,
              ),
              const SizedBox(width: 16),
              _buildNavItem(
                context,
                index: 1,
                icon: Icons.search,
                label: AppStrings.discover,
              ),
              const SizedBox(width: 16),
              _buildNavItem(
                context,
                index: 2,
                svgIcon: 'assets/icons/nav_highlights.svg',
                label: AppStrings.highlights,
              ),
              const SizedBox(width: 16),
              _buildNavItem(
                context,
                index: 3,
                icon: Icons.subscriptions,
                label: AppStrings.subscriptions,
              ),
              const SizedBox(width: 16),
              _buildNavItem(
                context,
                index: 4,
                icon: Icons.event,
                label: AppStrings.events,
              ),
            ],
          ),
        ),
      ),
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
              size: isSelected ? 28 : 24,
            ),
          if (svgIcon != null)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: isSelected ? 28 : 24,
              child: SvgPicture.asset(
                svgIcon,
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurface.withOpacity(0.6),
                fit: BoxFit.contain,
              ),
            ),
          const SizedBox(height: 4),
          LocalizedText(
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
