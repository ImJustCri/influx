import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../../global.dart';
import '../../theme.dart';
import '../app_container.dart';

class PeriodOverviewCard extends StatelessWidget {
  final String periodStartDate;
  final String periodEndDate;
  final double spent;
  final double budget;

  const PeriodOverviewCard({
    super.key,
    required this.periodStartDate,
    required this.periodEndDate,
    required this.spent,
    required this.budget,
  });

  bool get isOverBudget => spent > budget;

  double get progress => budget > 0 ? (spent / budget).clamp(0.0, 1.0) : 0.0;

  int get percentage => budget > 0 ? ((spent / budget) * 100).round() : 0;

  @override
  Widget build(BuildContext context) {
    final Color accent = isOverBudget ? Colors.red : AppColors.btnBackground;
    final double difference = (budget - spent).abs();

    return AppContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 20,
        children: [
          // Header: label + status pill
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Budget del periodo', style: AppTypography.containerBody),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(128),
                ),
                child: Text(
                  isOverBudget ? 'Budget superato' : '$percentage% usato',
                  style: AppTypography.roleTitle.copyWith(
                    fontSize: 12,
                    color: isOverBudget ? Colors.red : AppColors.white,
                  ),
                ),
              ),
            ],
          ),

          // Spent amount + budget
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                '${spent.toStringAsFixed(0)}$currency',
                style: AppTypography.budgetIndicator.copyWith(
                  color: isOverBudget ? Colors.red : AppColors.white,
                ),
              ),
              Text(
                'su ${budget.toStringAsFixed(0)}$currency di budget',
                style: AppTypography.containerBody,
              ),
            ],
          ),

          // Progress bar + remaining
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: progress),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(128),
                    child: Stack(
                      children: [
                        Container(
                          height: 12,
                          color: AppColors.white.withValues(alpha: 0.08),
                        ),
                        FractionallySizedBox(
                          widthFactor: value,
                          child: Container(height: 12, color: accent),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),

          // Date range
          AppContainer(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            borderRadius: 16,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.btnBackground.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    LucideIcons.calendar,
                    size: 16,
                    color: AppColors.btnBackground,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(periodStartDate, style: AppTypography.containerTitle),
                      Icon(
                        LucideIcons.arrow_right,
                        size: 16,
                        color: AppColors.white.withValues(alpha: 0.4),
                      ),
                      Text(periodEndDate, style: AppTypography.containerTitle),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}