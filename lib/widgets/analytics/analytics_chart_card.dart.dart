import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:numeral/numeral.dart';
import 'dart:math';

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
              child: Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: LineChart(
                  _createChartData(theme),
                ),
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
    
    // Calculate max Y value and add 20% padding
    final maxYValue = sortedSpots.reduce((a, b) => a.y > b.y ? a : b).y;
    final paddedMaxY = maxYValue + (maxYValue * 0.2); // 20% padding

    // Calculate nice round intervals for Y axis
    final double yInterval = _calculateNiceInterval(paddedMaxY);

    // Calculate X axis range based on selected time range
    final DateTime endDate = DateTime.now();
    final DateTime startDate = _getStartDate(selectedTimeRange);
    final double startX = startDate.millisecondsSinceEpoch.toDouble();
    final double endX = endDate.millisecondsSinceEpoch.toDouble();
    
    // Calculate nice interval for X axis based on time range
    final double xInterval = (endX - startX) / 4; // Show 5 points including start and end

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
              // Only show start date and exact end date
              final isStart = (value - startX).abs() < 1000; // Within 1 second tolerance
              final isEnd = (value - endX).abs() < 1000; // Within 1 second tolerance

              // Only show first and last date
              if (!isStart && !isEnd) {
                return const SizedBox.shrink();
              }

              // Use actual end date for the end label
              final displayDate = isEnd ? endDate : DateTime.fromMillisecondsSinceEpoch(value.toInt());

              // Add padding based on position
              final padding = EdgeInsets.only(
                left: isStart ? 8 : 0,
                right: isEnd ? 8 : 0,
              );

              return SideTitleWidget(
                axisSide: meta.axisSide,
                space: 8,
                child: Padding(
                  padding: padding,
                  child: Text(
                    DateFormat('MMM d').format(displayDate),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                    maxLines: 1,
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
              // Don't show negative values or values above maxY
              if (value < 0 || value > paddedMaxY) {
                return const SizedBox.shrink();
              }
              
              String displayValue = value.numeral();
              // For engagement rate, show as percentage
              if (title.toLowerCase().contains('rate')) {
                displayValue = '${value.toStringAsFixed(1)}%';
              }

              return SideTitleWidget(
                axisSide: meta.axisSide,
                space: 8,
                child: Text(
                  displayValue,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
              );
            },
            reservedSize: 40,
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
      minX: startX,
      maxX: endX,
      minY: 0,
      maxY: _roundToNiceNumber(paddedMaxY),
      lineBarsData: [
        LineChartBarData(
          spots: sortedSpots,
          isCurved: true,
          curveSmoothness: 0.2,
          preventCurveOverShooting: true,
          color: theme.colorScheme.primary,
          barWidth: 2,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(
            show: true,
            color: theme.colorScheme.primary.withOpacity(0.1),
            spotsLine: BarAreaSpotsLine(
              show: true,
              flLineStyle: FlLine(
                color: theme.colorScheme.primary.withOpacity(0.2),
                strokeWidth: 1,
              ),
            ),
          ),
        ),
      ],
      lineTouchData: LineTouchData(
        enabled: true,
        touchTooltipData: LineTouchTooltipData(
          tooltipRoundedRadius: 8,
          getTooltipItems: (List<LineBarSpot> touchedSpots) {
            return touchedSpots.map((LineBarSpot touchedSpot) {
              final date = DateTime.fromMillisecondsSinceEpoch(
                  touchedSpot.x.toInt());
              String value = touchedSpot.y.toString();
              
              // Format the value based on the metric type
              if (title.toLowerCase().contains('rate')) {
                value = '${touchedSpot.y.toStringAsFixed(1)}%';
              } else {
                value = touchedSpot.y.numeral();
              }

              return LineTooltipItem(
                '${DateFormat('MMM d').format(date)}\n$value',
                theme.textTheme.bodySmall!.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              );
            }).toList();
          },
        ),
      ),
    );
  }

  DateTime _getStartDate(String timeRange) {
    final now = DateTime.now();
    switch (timeRange) {
      case 'Last year':
        return now.subtract(const Duration(days: 365));
      case 'Last 30 days':
        return now.subtract(const Duration(days: 30));
      case 'Last 7 days':
        return now.subtract(const Duration(days: 7));
      case 'Today':
        return DateTime(now.year, now.month, now.day);
      default:
        return now.subtract(const Duration(days: 30));
    }
  }

  double _calculateNiceInterval(double maxValue) {
    // Find the magnitude of the max value
    final magnitude = (maxValue == 0) ? 0 : (log(maxValue) / ln10).floor();
    final power = pow(10, magnitude).toDouble();
    
    // Calculate a nice interval that will give us 4-7 grid lines
    final normalized = maxValue / power;
    late final double interval;
    
    if (normalized < 1.5) {
      interval = (0.2 * power).toDouble();
    } else if (normalized < 3) {
      interval = (0.5 * power).toDouble();
    } else if (normalized < 7) {
      interval = power;
    } else {
      interval = (2 * power).toDouble();
    }
    
    return interval;
  }

  double _roundToNiceNumber(double value) {
    final interval = _calculateNiceInterval(value);
    return (value / interval).ceil() * interval;
  }
}