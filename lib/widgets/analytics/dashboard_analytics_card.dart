import 'package:flutter/material.dart';
import 'package:pov/themes/app_fonts.dart';

class DashboardAnalyticsCard extends StatefulWidget {
  final List<DashboardAnalyticsItem> items;
  final List<String> timeRanges;
  final Function(String) onTimeRangeChanged;

  const DashboardAnalyticsCard({
    super.key,
    required this.items,
    required this.timeRanges,
    required this.onTimeRangeChanged,
  });

  @override
  _DashboardAnalyticsCardState createState() => _DashboardAnalyticsCardState();
}

class _DashboardAnalyticsCardState extends State<DashboardAnalyticsCard> {
  late String _selectedTimeRange;

  @override
  void initState() {
    super.initState();
    _selectedTimeRange = widget.timeRanges.first;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Latest Analytics',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    // TODO: Implement see more functionality
                  },
                  child: Text(
                    'See more',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            DropdownButton<String>(
              value: _selectedTimeRange,
              icon: Icon(Icons.arrow_drop_down,
                  color: theme.colorScheme.onSurface.withOpacity(0.6)),
              iconSize: 24,
              elevation: 16,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
                fontFamily: 'GilroyMedium',
              ),
              underline: Container(
                height: 2,
                color: Colors.transparent,
              ),
              onChanged: (String? newValue) {
                if (newValue != null) {
                  setState(() {
                    _selectedTimeRange = newValue;
                  });
                  widget.onTimeRangeChanged(newValue);
                }
              },
              items: widget.timeRanges
                  .map<DropdownMenuItem<String>>((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            ...widget.items,
          ],
        ),
      ),
    );
  }
}

class DashboardAnalyticsItem extends StatelessWidget {
  final String label;
  final String value;
  final bool isCurrency;
  const DashboardAnalyticsItem({
    super.key,
    required this.label,
    required this.value,
    this.isCurrency = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(50),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.8),
              fontFamily: AppFonts.gilroyMedium,
            ),
          ),
          Text(
            isCurrency ? '\$$value' : value,
            style: theme.textTheme.titleMedium
                ?.copyWith(color: theme.colorScheme.primary),
          ),
        ],
      ),
    );
  }
}
