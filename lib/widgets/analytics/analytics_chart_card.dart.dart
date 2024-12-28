import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:numeral/numeral.dart';

class AnalyticsChartCard extends StatelessWidget {
  final List<FlSpot> spots;
  final String title;
  final List<String> timeRanges;
  final Function(String) onTimeRangeChanged;
  final bool isCurrency;
  final double? minY;
  final double? maxY;
  final String selectedTimeRange;

  const AnalyticsChartCard({
    super.key,
    required this.spots,
    required this.title,
    required this.timeRanges,
    required this.onTimeRangeChanged,
    required this.selectedTimeRange,
    this.isCurrency = false,
    this.minY,
    this.maxY,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    if (spots.isEmpty) {
      return Card(
        color: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.titleLarge?.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 200),
              Center(
                child: Text(
                  'No data available',
                  style: textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButton<String>(
              value: selectedTimeRange,
              icon: Icon(Icons.arrow_drop_down,
                  color: theme.colorScheme.onSurface.withOpacity(0.7)),
              iconSize: 24,
              elevation: 16,
              style: textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.7)),
              dropdownColor: theme.colorScheme.surface,
              underline: Container(height: 2, color: Colors.transparent),
              onChanged: (String? newValue) {
                if (newValue != null) {
                  onTimeRangeChanged(newValue);
                }
              },
              items: timeRanges.map<DropdownMenuItem<String>>((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: LineChart(
                _createChartData(theme),
              ),
            ),
            const SizedBox(height: 12)
          ],
        ),
      ),
    );
  }

  LineChartData _createChartData(ThemeData theme) {
    if (spots.isEmpty) {
      return LineChartData(
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
      );
    }

    // Sort spots by x value (date) to ensure correct ordering
    final sortedSpots = List<FlSpot>.from(spots)..sort((a, b) => a.x.compareTo(b.x));
    
    // Calculate intervals
    final double xInterval = ((sortedSpots.last.x - sortedSpots.first.x) / 4).clamp(1, double.infinity);
    final double yInterval = ((maxY ?? sortedSpots.reduce((a, b) => a.y > b.y ? a : b).y) / 5).clamp(1, double.infinity);

    return LineChartData(
      gridData: FlGridData(
        show: true,
        drawHorizontalLine: true,
        drawVerticalLine: true,
        horizontalInterval: yInterval,
        verticalInterval: xInterval,
        getDrawingHorizontalLine: (value) {
          return FlLine(
            color: theme.colorScheme.onSurface.withOpacity(0.05),
            strokeWidth: 1,
          );
        },
        getDrawingVerticalLine: (value) {
          return FlLine(
            color: theme.colorScheme.onSurface.withOpacity(0.05),
            strokeWidth: 1,
          );
        },
      ),
      titlesData: FlTitlesData(
        show: true,
        rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 30,
            interval: xInterval,
            getTitlesWidget: (double value, TitleMeta meta) {
              final date = DateTime.fromMillisecondsSinceEpoch(value.toInt());
              final isStart = value == sortedSpots.first.x;
              final isEnd = value == sortedSpots.last.x;

              // Only show first and last date
              if (!isStart && !isEnd) {
                return const SizedBox.shrink();
              }

              return SideTitleWidget(
                axisSide: meta.axisSide,
                space: 16,
                child: Padding(
                  padding: EdgeInsets.only(
                    left: isStart ? 8 : 0,
                    right: isEnd ? 8 : 0,
                  ),
                  child: Text(
                    DateFormat('MMM d').format(date),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: yInterval,
            getTitlesWidget: (value, meta) {
              // Don't show negative values
              if (value < 0) return const SizedBox.shrink();
              
              return SideTitleWidget(
                axisSide: meta.axisSide,
                space: 8,
                child: Text(
                  value.numeral(),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              );
            },
            reservedSize: 36,
          ),
        ),
      ),
      borderData: FlBorderData(
        show: true,
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.onSurface.withOpacity(0.1)),
          left: BorderSide(color: theme.colorScheme.onSurface.withOpacity(0.1)),
        ),
      ),
      minX: sortedSpots.first.x,
      maxX: sortedSpots.last.x,
      minY: minY ?? 0, // Start from 0 instead of minimum value
      maxY: maxY ?? (sortedSpots.reduce((a, b) => a.y > b.y ? a : b).y * 1.1), // Add 10% padding
      lineBarsData: [
        LineChartBarData(
          spots: sortedSpots,
          isCurved: true,
          color: theme.colorScheme.primary,
          barWidth: 3,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(
            show: true,
            color: theme.colorScheme.primary.withOpacity(0.1),
          ),
        ),
      ],
    );
  }
}