import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:influx/widgets/app_container.dart';
import 'package:influx/widgets/expenses/all_expenses_page.dart';
import 'package:influx/widgets/page_padding.dart';
import 'package:influx/widgets/settings_tile.dart';
import 'package:influx/widgets/skeleton_loader.dart';
import '../../models/expense_data.dart';
import '../../providers/periods/user_period_providers.dart';
import '../../theme.dart';
import 'package:influx/providers/expenses/expenses_provider.dart';
import '../../widgets/charts/category_donut_chart.dart';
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
                if (expenses.isEmpty) {
                  return StatusContainer(
                    icon: LucideIcons.book_search,
                    title: "Niente da vedere qui",
                    description: "Che ne dici di aggiungere una nuova spesa?",
                  );
                }

                final double totalSpent = expenses.fold(
                  0.0,
                  (sum, item) => sum + item.numericAmount,
                );

                // Group expenses by categories
                final Map<String, List<ExpenseData>> categories = {};
                for (final expense in expenses) {
                  categories.putIfAbsent(expense.categoryName, () => []).add(expense);
                }

                // Total per category, then sort so the biggest share comes first
                final categoryTotals = categories.entries.map((entry) {
                  final spent = entry.value.fold<double>(
                    0.0,
                    (sum, item) => sum + item.numericAmount,
                  );
                  return MapEntry(entry.value, spent);
                }).toList()
                  ..sort((a, b) => b.value.compareTo(a.value));

                // Convert to donut chart data
                final donutData = categoryTotals.map((entry) {
                  final categoryInfo = entry.key.first;
                  return CategoryDonutData(
                    label: categoryInfo.categoryName,
                    amount: entry.value,
                    color: Color(int.parse(categoryInfo.categoryColor, radix: 16)),
                  );
                }).toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // One comprehensive widget: total, count, change and chart
                    userPeriodsAsync.when(
                      data: (periods) {
                        final List<double> chartValues = [];

                        if (periods.isEmpty) {
                          chartValues.add(totalSpent);
                          chartValues.add(totalSpent);
                        } else if (periods.length == 1) {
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
                    ),

                    const SizedBox(height: 24),

                    // Category breakdown donut chart
                    if (donutData.length >= 2)
                      AppContainer(
                        padding: const EdgeInsets.all(8),
                        child: CategoryDonutChart(
                          data: donutData,
                          totalSpent: totalSpent,
                        ),
                      ),

                    if (donutData.length >= 2) const SizedBox(height: 24),

                    SettingsTile(
                      icon: LucideIcons.list_collapse,
                      title: "Vedi tutte le spese del periodo",
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AllExpensesPage(isGroupView: false),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 32),
                    Column(
                      spacing: 16,
                      children: categoryTotals.map((entry) {
                        final categoryInfo = entry.key.first;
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
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
