import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:influx/widgets/expenses/all_expenses_page.dart';
import 'package:influx/widgets/page_padding.dart';
import 'package:influx/widgets/settings_tile.dart';
import 'package:influx/widgets/skeleton_loader.dart';
import 'package:influx/widgets/smooth_page_route.dart';
import '../../models/expense_data.dart';
import '../../providers/periods/user_period_providers.dart';
import '../../theme.dart';
import 'package:influx/providers/expenses/expenses_provider.dart';
import '../../widgets/charts/simple_trend_chart.dart';
import '../../widgets/expenses/expense_category_bar.dart';
import '../../widgets/status_container.dart';

class ExpensesPage extends ConsumerStatefulWidget {
  const ExpensesPage({super.key});

  @override
  ConsumerState<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends ConsumerState<ExpensesPage> {
  @override
  Widget build(BuildContext context) {
    final expensesAsync = ref.watch(fetchExpenses);
    final userPeriodsAsync = ref.watch(userPeriodProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        toolbarHeight: 72,
        title: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          child: Text(
            'Le mie spese',
            style: AppTypography.pageTitle,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(activePeriodExpensesProvider);
          ref.invalidate(userPeriodProvider);
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(
            bottom: 124,
          ),
          physics: const AlwaysScrollableScrollPhysics(),
          child: PagePadding(
            child: expensesAsync.when(
              loading: () => const Column(
                children: [
                  SkeletonChart(),
                  SizedBox(height: 24),
                  SkeletonCard(height: 60),
                  SizedBox(height: 32),
                  SkeletonCard(height: 60),
                  SizedBox(height: 16),
                  SkeletonCard(height: 60),
                ],
              ),
              error: (error, stack) => Center(
                child: Text(error.toString()),
              ),
              data: (expenses) {
                // Use the aggregation provider instead of computing in build()
                final aggregation = ref.watch(expensesAggregationProvider(expenses));
                final totalSpent = aggregation.totalSpent;
                final categories = aggregation.byCategory;

                // Compute per-category totals and sort biggest share first
                final categoryTotals = categories.entries.map((entry) {
                  final categoryExpenses = entry.value;
                  final spent = categoryExpenses.fold<double>(
                    0.0,
                    (sum, item) => sum + item.numericAmount,
                  );
                  return MapEntry(categoryExpenses.first, spent);
                }).toList()
                  ..sort((a, b) => b.value.compareTo(a.value));

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= AppBreakpoints.contentTwoColumn;

                    final chartSection = userPeriodsAsync.when(
                      data: (periods) {
                        if (periods.isEmpty) {
                          return StatusContainer(
                            icon: LucideIcons.chart_column,
                            title: "Troppo presto per fare i conti",
                            description: "Per vedere quanto hai speso rispetto al periodo scorso, servono almeno due periodi registrati.",
                          );
                        }

                        final List<double> chartValues = [];

                        if (periods.length == 1) {
                          chartValues.add(periods[0].spent);
                          chartValues.add(totalSpent);
                        } else {
                          chartValues.add(periods[1].spent);
                          chartValues.add(periods[0].spent);
                          chartValues.add(totalSpent);
                        }

                        return SimpleTrendChart(
                          values: chartValues,
                          expensesCount: expenses.length,
                        );
                      },
                      loading: () => const SkeletonChart(),
                      error: (_, _) => StatusContainer(
                        icon: LucideIcons.cross,
                        title: "Errore",
                        description: "Qualcosa non è andato a buon fine durante il caricamento",
                      ),
                    );

                    final seeAllTile = SettingsTile(
                      icon: LucideIcons.list_collapse,
                      title: "Vedi tutte le spese del periodo",
                      onTap: () {
                        Navigator.of(context).pushSmooth(
                          const AllExpensesPage(isGroupView: false),
                        );
                      },
                    );

                    final categoryBars = Column(
                      spacing: 16,
                      children: categoryTotals.map((entry) {
                        final categoryInfo = entry.key;
                        final double categorySpent = entry.value;

                        return ExpenseCategoryBar(
                          categoryName: categoryInfo.categoryName,
                          categoryIcon: categoryInfo.categoryIcon,
                          categoryColor: categoryInfo.categoryColor,
                          amount: categorySpent,
                          percentage: totalSpent == 0 ? 0 : categorySpent / totalSpent,
                          categoryId: categoryInfo.categoryId,
                        );
                      }).toList(),
                    );

                    if (expenses.isEmpty) {
                      return StatusContainer(
                        icon: LucideIcons.book_search,
                        title: "Niente da vedere qui",
                        description: "Che ne dici di aggiungere una nuova spesa?",
                      );
                    }

                    if (isWide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                chartSection,
                                const SizedBox(height: 24),
                                seeAllTile,
                              ],
                            ),
                          ),
                          const SizedBox(width: 24),
                          Expanded(child: categoryBars),
                        ],
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        chartSection,
                        const SizedBox(height: 24),
                        seeAllTile,
                        const SizedBox(height: 32),
                        categoryBars,
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
