import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pov/themes/app_fonts.dart';

class DashboardAnalyticsCard extends StatelessWidget {
  final List<DashboardAnalyticsItem> items;
  final List<String> timeRanges;
  final Function(String) onTimeRangeChanged;
  final String selectedTimeRange;
  final String title;

  const DashboardAnalyticsCard({
    super.key,
    required this.items,
    required this.timeRanges,
    required this.onTimeRangeChanged,
    required this.selectedTimeRange,
    this.title = 'Latest Analytics',
  });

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
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                )
              ],
            ),
            DropdownButton<String>(
              value: selectedTimeRange,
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
                  onTimeRangeChanged(newValue);
                }
              },
              items: timeRanges
                  .map<DropdownMenuItem<String>>((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            ...items,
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
          Row(
            children: [
              if (isCurrency)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: SvgPicture.asset(
                    'assets/icons/pov_coin.svg',
                    width: 16,
                    height: 16,
                  ),
                ),
              Text(
                value,
                style: theme.textTheme.titleMedium
                    ?.copyWith(color: theme.colorScheme.primary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
