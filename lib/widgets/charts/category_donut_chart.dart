import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme.dart';

class CategoryDonutChart extends StatelessWidget {
  final List<CategoryDonutData> data;
  final double totalSpent;
  final Function(int index)? onSegmentTap;

  const CategoryDonutChart({
    super.key,
    required this.data,
    required this.totalSpent,
    this.onSegmentTap,
  });

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty || totalSpent == 0) {
      return const SizedBox.shrink();
    }

    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          // Donut chart
          Expanded(
            flex: 1,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 40,
                sections: _buildSections(),
                pieTouchData: PieTouchData(
                  enabled: onSegmentTap != null,
                  touchCallback: (event, response) {
                    if (event is! FlTapUpEvent || response == null) return;
                    final index = response.touchedSection?.touchedSectionIndex;
                    if (index != null && index >= 0 && index < data.length) {
                      HapticFeedback.selectionClick();
                      onSegmentTap?.call(index);
                    }
                  },
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          // Legend
          Expanded(
            flex: 1,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: data.take(5).map((item) {
                final percentage = (item.amount / totalSpent * 100).toStringAsFixed(0);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: item.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item.label,
                          style: AppTypography.containerBody,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '$percentage%',
                        style: AppTypography.containerBody.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  List<PieChartSectionData> _buildSections() {
    return data.asMap().entries.map((entry) {
      final index = entry.key;
      final item = entry.value;
      final percentage = item.amount / totalSpent;
      final isTouched = false; // Could track touched state

      return PieChartSectionData(
        color: item.color,
        value: item.amount,
        title: '',
        radius: isTouched ? 60 : 50,
        titleStyle: const TextStyle(
          fontSize: 0,
        ),
      );
    }).toList();
  }
}

class CategoryDonutData {
  final String label;
  final double amount;
  final Color color;

  const CategoryDonutData({
    required this.label,
    required this.amount,
    required this.color,
  });
}
