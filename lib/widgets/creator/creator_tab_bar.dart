import 'package:flutter/material.dart';

class CreatorTabBar extends StatelessWidget {
  final TabController tabController;

  const CreatorTabBar({super.key, required this.tabController});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.onSurface.withOpacity(0.1),
            width: 1,
          ),
        ),
      ),
      child: TabBar(
        controller: tabController,
        labelColor: theme
            .colorScheme.onPrimary, // Updated for better contrast in dark mode
        unselectedLabelColor: theme.colorScheme.onSurface
            .withOpacity(0.7), // Adjusted opacity for better visibility
        indicatorColor: theme.colorScheme.primary,
        indicatorWeight: 2,
        labelStyle: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.bold,
          fontSize: 15,
        ),
        unselectedLabelStyle: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.normal,
          fontSize: 15,
        ),
        labelPadding: const EdgeInsets.symmetric(horizontal: 8.0),
        tabs: const [
          Tab(text: 'Visions'),
          Tab(text: 'Highlights'),
          Tab(text: 'Events'),
          Tab(text: 'For Me'),
        ],
      ),
    );
  }
}
