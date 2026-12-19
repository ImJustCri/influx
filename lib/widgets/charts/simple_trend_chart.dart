import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:influx/theme.dart';

import '../../pages/simple_trend_chart_page.dart';
import '../app_container.dart';
import '../smooth_page_route.dart';

class SimpleTrendChart extends StatefulWidget {
  final List<double> values;
  final String title;
  final int? expensesCount;
  final Function(int index)? onPointTap;

  const SimpleTrendChart({
    super.key,
    required this.values,
    this.title = "Spesi in questo periodo",
    this.expensesCount,
    this.onPointTap,
  }) : assert(
  values.length >= 2 && values.length <= 3,
  'I valori devono essere 2 o 3.',
  );

  @override
  State<SimpleTrendChart> createState() => _SimpleTrendChartState();
}

class _SimpleTrendChartState extends State<SimpleTrendChart> {
  int? _touchedIndex;

  double get percentChange {
    final previousValue = widget.values[widget.values.length - 2];
    final currentValue = widget.values.last;

    if (previousValue == 0) return 0;
    return ((currentValue - previousValue) / previousValue) * 100;
  }

  @override
  Widget build(BuildContext context) {
    final isUp = percentChange >= 0;
    final color = isUp ? Colors.redAccent : Colors.greenAccent;

    final minY = widget.values.reduce(math.min);
    final maxY = widget.values.reduce(math.max);
    final range = maxY - minY;
    final padding = range == 0 ? 1.0 : range * 0.25;

    final spots = widget.values
        .asMap()
        .entries
        .map((entry) => FlSpot(entry.key.toDouble(), entry.value))
        .toList();

    return InkWell(
      borderRadius: BorderRadius.circular(32),
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.of(context).pushSmooth(
          SimpleTrendChartPage(
            values: widget.values,
            title: widget.title,
          ),
        );
      },
      child: AppContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.title,
                  style: AppTypography.containerBody,
                ),
                if (widget.expensesCount != null)
                  Text(
                    '${widget.expensesCount} spese',
                    style: AppTypography.containerBody.copyWith(
                      color: AppColors.whiteDim,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              "${isUp ? '+' : ''}${percentChange.toStringAsFixed(0)}%",
              style: TextStyle(
                color: color,
                fontSize: 34,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 80,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: (widget.values.length - 1).toDouble(),
                  minY: minY - padding,
                  maxY: maxY + padding,
                  gridData: const FlGridData(show: false),
                  titlesData: const FlTitlesData(show: false),
                  borderData: FlBorderData(show: false),
                  lineTouchData: LineTouchData(
                    enabled: true,
                    touchCallback: (event, response) {
                      if (event is FlTapUpEvent) {
                        final spotIndex = response?.lineBarSpots?.first.spotIndex;
                        if (spotIndex != null) {
                          HapticFeedback.selectionClick();
                          setState(() => _touchedIndex = spotIndex);
                          widget.onPointTap?.call(spotIndex);
                        }
                      }
                    },
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (spot) => AppColors.backgroundAccent,
                      getTooltipItems: (touchedSpots) {
                        return touchedSpots.map((spot) {
                          final index = spot.spotIndex;
                          final value = widget.values[index];
                          return LineTooltipItem(
                            '€${value.toStringAsFixed(2)}',
                            const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          );
                        }).toList();
                      },
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: false,
                      barWidth: 5,
                      color: color,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (spot, percent, barData, index) {
                          final isTouched = _touchedIndex == index;
                          return FlDotCirclePainter(
                            radius: isTouched ? 8 : 5,
                            color: isTouched ? Colors.white : color,
                            strokeWidth: 2,
                            strokeColor: color,
                          );
                        },
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            color.withAlpha(50),
                            color.withAlpha(0),
                          ],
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
}
