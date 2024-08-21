import 'package:flutter/material.dart';

class CreatorTabBar extends StatelessWidget {
  final TabController tabController;

  const CreatorTabBar({Key? key, required this.tabController}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return TabBar(
      controller: tabController,
      labelStyle: theme.textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.bold,
      ),
      unselectedLabelStyle: theme.textTheme.bodyMedium,
      labelColor: colorScheme.primary,
      unselectedLabelColor: colorScheme.onSurface.withOpacity(0.6),
      indicatorColor: colorScheme.primary,
      indicatorSize: TabBarIndicatorSize.label,
      tabs: const [
        Tab(text: 'Visions'),
        Tab(text: 'Highlights'),
        Tab(text: 'Events'),
      ],
    );
  }
}
