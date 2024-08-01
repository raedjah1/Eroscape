import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:numeral/numeral.dart';

class AnalyticsChartCard extends StatefulWidget {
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
  _AnalyticsChartCardState createState() => _AnalyticsChartCardState();
}

class _AnalyticsChartCardState extends State<AnalyticsChartCard> {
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
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontFamily: 'GilroyBold',
                color: theme.colorScheme.onSurface,
              ),
            ),
            DropdownButton<String>(
              value: _selectedTimeRange,
              icon: Icon(Icons.arrow_drop_down,
                  color: theme.colorScheme.onSurface.withOpacity(0.6)),
              iconSize: 24,
              elevation: 16,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.6)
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
            SizedBox(
              height: 220,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    horizontalInterval: 10000,
                    verticalInterval: 1,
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
                    rightTitles:
                        const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles:
                        const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 42,
                        interval: 1,
                        getTitlesWidget: (double value, TitleMeta meta) =>
                            bottomTitleWidgets(value, meta, theme),
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 10000,
                        getTitlesWidget: (double value, TitleMeta meta) =>
                            leftTitleWidgets(value, meta, theme),
                        reservedSize: 32,
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  minX: 0,
                  maxX: 30,
                  minY: 30000,
                  maxY: 60000,
                  lineBarsData: [
                    LineChartBarData(
                      spots: widget.spots,
                      isCurved: true,
                      gradient: LinearGradient(
                        colors: [
                          theme.colorScheme.primary.withOpacity(0.5),
                          theme.colorScheme.primary
                        ],
                      ),
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          colors: [
                            theme.colorScheme.primary.withOpacity(0.1),
                            theme.colorScheme.primary.withOpacity(0.2),
                          ],
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget bottomTitleWidgets(double value, TitleMeta meta, ThemeData theme) {
    final style = TextStyle(
      color: theme.colorScheme.onSurface.withOpacity(0.6),
      fontWeight: FontWeight.bold,
      fontSize: 12,
    );
    Widget text;
    switch (value.toInt()) {
      case 0:
        text = Padding(
            padding: const EdgeInsets.only(left: 48),
            child: Text('May 31', style: style));
        break;
      case 30:
        text = Padding(
              padding: const EdgeInsets.only(right: 48),
              child: Text('June 27', style: style));
        break;
      default:
        text = const Text('');
        break;
    }

    return SideTitleWidget(
      axisSide: meta.axisSide,
      space: 16, // Increased space between label and axis
      child: Transform.rotate(
        angle: 0, // Slight rotation to prevent overlap
        child: text,
      ),
    );
  }

  Widget leftTitleWidgets(double value, TitleMeta meta, ThemeData theme) {
    final style = TextStyle(
      color: theme.colorScheme.onSurface.withOpacity(0.6),
      fontWeight: FontWeight.bold,
      fontSize: 12,
    );

    return Text(value.numeral(), style: style, textAlign: TextAlign.left);
  }
}
