import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RecentSearchesWidget extends StatelessWidget {
  final Set<String> recentSearches; // Changed to Set
  final Function(String) onSearchSelected;
  final VoidCallback onClearAll;

  const RecentSearchesWidget({
    super.key,
    required Set<String> recentSearches, // Changed parameter type
    required this.onSearchSelected,
    required this.onClearAll,
  }) : recentSearches = recentSearches; // Initialize Set field

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (recentSearches.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      constraints: const BoxConstraints(maxHeight: 200),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.onSurface.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Searches',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: theme.colorScheme.onSurface.withOpacity(0.8),
                  ),
                ),
                TextButton.icon(
                  onPressed: onClearAll,
                  icon: Icon(
                    Icons.clear_all,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  label: Text(
                    'Clear All',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: recentSearches.length,
              itemBuilder: (context, index) {
                final search = recentSearches
                    .elementAt(index); // Changed to elementAt for Set
                return ListTile(
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  leading: Icon(
                    Icons.history,
                    size: 16,
                    color: theme.colorScheme.onSurface.withOpacity(0.5),
                  ),
                  title: Text(
                    search,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.8),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    icon: Icon(
                      Icons.north_west,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => onSearchSelected(search),
                  ),
                  onTap: () => onSearchSelected(search),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
