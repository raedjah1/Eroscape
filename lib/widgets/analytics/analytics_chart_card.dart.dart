import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:numeral/numeral.dart';

class AnalyticsChartCard extends StatelessWidget {
  final List<FlSpot> spots;
  final String title;
  final List<String> timeRanges;
  final Function(String) onTimeRangeChanged;

  const AnalyticsChartCard({
    super.key,
    required this.spots,
    required this.title,
    required this.timeRanges,
    required this.onTimeRangeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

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
              value: timeRanges.first,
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
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    horizontalInterval: 5000,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: theme.colorScheme.onSurface.withOpacity(0.1),
                        strokeWidth: 1,
                      );
                    },
                    getDrawingVerticalLine: (value) {
                      return FlLine(
                        color: theme.colorScheme.onSurface.withOpacity(0.1),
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
                        interval: spots.last.x - spots.first.x,
                        getTitlesWidget: (double value, TitleMeta meta) {
                          final isStart = value == spots.first.x;
                          final date = DateTime.fromMillisecondsSinceEpoch(
                              value.toInt());

                          return SideTitleWidget(
                            axisSide: meta.axisSide,
                            space: 16,
                            child: Padding(
                              padding: EdgeInsets.only(
                                  left: isStart ? 48 : 0,
                                  right: !isStart ? 48 : 0),
                              child: Text(
                                DateFormat('MMM d').format(date),
                                style: textTheme.bodyMedium?.copyWith(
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
                        interval: 10000,
                        getTitlesWidget: (value, meta) {
                          return SideTitleWidget(
                            axisSide: meta.axisSide,
                            space: 8,
                            child: Text(
                              value.numeral(),
                              style: textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          );
                        },
                        reservedSize: 36,
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  minX: spots.first.x,
                  maxX: spots.last.x,
                  minY: 30000,
                  maxY: 60000,
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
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
                ),
              ),
            ),
            const SizedBox(height: 12)
          ],
        ),
      ),
    );
  }
}