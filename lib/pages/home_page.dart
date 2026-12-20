import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:influx/providers/expenses/expenses_provider.dart';
import 'package:influx/theme.dart';
import 'package:influx/widgets/home/home_app_bar.dart';
import 'package:influx/widgets/page_padding.dart';
import 'package:influx/widgets/skeleton_loader.dart';
import '../models/expense_data.dart';
import '../providers/expenses/total_expenses_provider.dart';
import '../widgets/home/budget_card.dart';
import '../widgets/home/recent_expenses_section.dart';

class HomePage extends ConsumerStatefulWidget {
  final bool showAppBar;

  const HomePage({super.key, this.showAppBar = true});

  @override
  ConsumerState<HomePage> createState() => HomePageState();
}

class HomePageState extends ConsumerState<HomePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _refreshKey = 0;

  static const _totalDuration = Duration(milliseconds: 900);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _totalDuration);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _refreshData() async {
    ref.invalidate(activePeriodExpensesProvider);
    ref.invalidate(totalExpensesProvider);

    await ref.read(fetchLatestExpenses(3).future);

    if (mounted) {
      setState(() => _refreshKey++);
      _controller
        ..reset()
        ..forward();
    }
  }

  Widget _buildAnimatedSection({
    required Widget child,
    required double start,
    required double end,
    required Key key,
    Offset slideFrom = const Offset(0, 0.06),
  }) {
    final fade = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, end, curve: Curves.easeOut),
    );
    final slide = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );

    return AnimatedBuilder(
      key: key,
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: fade.value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(
              slideFrom.dx * (1 - slide.value),
              slideFrom.dy * MediaQuery.of(context).size.height * (1 - slide.value),
            ),
            child: child,
          ),
        );
      },
      child: child,
    );
  }

  /// Wave image pinned to the top of the home page (mobile only).
  /// The bottom fades out via ShaderMask so it blends into the background.
  Widget _buildWaveBackground(double screenHeight) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: screenHeight * 0.45,
      child: ShaderMask(
        shaderCallback: (rect) {
          return const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black,
              Colors.black,
              Colors.transparent,
            ],
            stops: [0.0, 0.55, 1.0],
          ).createShader(rect);
        },
        blendMode: BlendMode.dstIn,
        child: Image.asset(
          'assets/others/wave_background.png',
          fit: BoxFit.fill,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (context, error, stackTrace) =>
              const SizedBox.shrink(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recurringExpensesAsync = ref.watch(fetchRecurringExpenses);
    final expensesAsync = ref.watch(fetchLatestExpenses(5));
    final totalExpensesAsync = ref.watch(totalExpensesProvider);

    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    // Same breakpoint the shell uses to pick the mobile layout, so the
    // wave only ever appears in mobile mode and never on desktop.
    final showWave = !AppBreakpoints.isDesktop(screenWidth);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          if (showWave) _buildWaveBackground(screenHeight),
          RefreshIndicator(
            onRefresh: _refreshData,
            color: AppColors.purple,
            backgroundColor: AppColors.backgroundAccent,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 128),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: screenHeight,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.showAppBar)
                      _buildAnimatedSection(
                        key: ValueKey('app_bar_$_refreshKey'),
                        start: 0.0,
                        end: 0.55,
                        child: const HomeAppBar(),
                      ),
                    PagePadding(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth >= AppBreakpoints.contentTwoColumn;

                          final budgetCard = _buildAnimatedSection(
                            key: ValueKey('budget_card_$_refreshKey'),
                            start: 0.15,
                            end: 0.7,
                            child: BudgetCard(
                              totalExpenses: totalExpensesAsync.maybeWhen(
                                data: (total) => total,
                                orElse: () => 0.0,
                              ),
                            ),
                          );

                          final expensesSection = _buildAnimatedSection(
                            key: ValueKey('expenses_section_$_refreshKey'),
                            start: 0.3,
                            end: 1.0,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              switchInCurve: Curves.easeIn,
                              switchOutCurve: Curves.easeOut,
                              child: expensesAsync.when(
                                loading: () => Column(
                                  key: const ValueKey('loading_status'),
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SkeletonLoader(
                                      width: 100,
                                      height: 18,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    const SizedBox(height: 12),
                                    ...List.generate(3, (_) => const SkeletonExpenseItem()),
                                  ],
                                ),
                                data: (expenses) {
                                  final List<ExpenseData> recurringExpenses =
                                      recurringExpensesAsync.maybeWhen(
                                    data: (recurring) => recurring,
                                    orElse: () => [],
                                  );

                                  return RecentExpensesSection(
                                    key: ValueKey('recent_expenses_$_refreshKey'),
                                    expenses: expenses,
                                    recurringExpenses: recurringExpenses,
                                    isWide: isWide,
                                  );
                                },
                                error: (error, stack) => Text(
                                  error.toString(),
                                  key: const ValueKey('error_status'),
                                ),
                              ),
                            ),
                          );

                          if (isWide) {
                            // Two-column grid on wide screens — 50/50 split
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 1,
                                  child: budgetCard,
                                ),
                                const SizedBox(width: 24),
                                Expanded(
                                  flex: 1,
                                  child: expensesSection,
                                ),
                              ],
                            );
                          }

                          // Single column on narrow screens
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              budgetCard,
                              const SizedBox(height: 24),
                              expensesSection,
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
