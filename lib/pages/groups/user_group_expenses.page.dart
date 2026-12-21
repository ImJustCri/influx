import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:influx/widgets/app_container.dart';
import 'package:intl/intl.dart';
import 'package:influx/theme.dart';
import 'package:influx/widgets/page_padding.dart';
import '../../models/expense_data.dart';
import '../../providers/expenses/expenses_provider.dart';
import '../../widgets/expenses/expense_item.dart';
import '../../widgets/status_container.dart';
import '../../widgets/constrained_app_bar.dart';

class UserGroupExpensesPage extends ConsumerWidget {
  final String userId;
  final String groupId;
  final String groupName;
  final String userName;
  final String? userPfp;
  final bool isCurrentUserGroupAdmin;

  const UserGroupExpensesPage({
    super.key,
    required this.userId,
    required this.groupId,
    required this.userName,
    this.userPfp,
    required this.groupName,
    required this.isCurrentUserGroupAdmin,
  });

  /// Helper function to group expenses by formatted date string
  Map<String, List<ExpenseData>> _groupExpensesByDate(List<ExpenseData> expenses) {
    final Map<String, List<ExpenseData>> grouped = {};

    for (final expense in expenses) {
      final DateTime date = expense.purchaseDate;
      final String dateHeader = DateFormat('dd MMMM yyyy', 'it_IT').format(date);

      grouped.putIfAbsent(dateHeader, () => []).add(expense);
    }

    return grouped;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expensesAsync = ref.watch(
      fetchExpensesByUserAndGroupProvider((userId, groupId)),
    );

    return Scaffold(
      appBar: ConstrainedAppBar(
        appBar: AppBar(
        toolbarHeight: 72,
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      ),
      body: SingleChildScrollView(
        child: PagePadding(
          constrainWidth: true,
          child: expensesAsync.when(
            data: (expenses) {
              // Separate recurring and non-recurring expenses
              final recurringExpenses = expenses.where((e) => e.isRecurring).toList();
              final nonRecurringExpenses = expenses.where((e) => !e.isRecurring).toList();

              final groupedExpenses = _groupExpensesByDate(nonRecurringExpenses);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Column(
                    spacing: 24,
                    children: [
                      CircleAvatar(
                        radius: 48,
                        backgroundImage: NetworkImage(
                          userPfp ?? 'https://i.pinimg.com/736x/f9/b6/ee/f9b6ee085996dee0e22ddc52dda03ac2.jpg',
                        ),
                      ),
                      Column(
                        spacing: 8,
                        children: [
                          Text(userName, style: AppTypography.username, textAlign: TextAlign.center),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            spacing: 8,
                            children: [
                              const Icon(LucideIcons.users, size: 16),
                              Text(groupName, style: AppTypography.userEmailSubtitle, textAlign: TextAlign.center),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 48),

                  if (expenses.isNotEmpty) ...[
                    // Recurring Expenses Section
                    if (recurringExpenses.isNotEmpty) ...[
                      AppContainer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8.0),
                              child: Text(
                                "Spese ricorrenti",
                                style: AppTypography.containerTitle,
                              ),
                            ),
                            ...recurringExpenses.map(
                                  (expense) {
                                return ExpenseItem(
                                  categoryColor: expense.categoryColor,
                                  categoryIcon: expense.categoryIcon,
                                  categoryName: expense.categoryName,
                                  title: expense.title,
                                  amount: expense.amount,
                                  purchaseDate: expense.purchaseDate,
                                  description: expense.description,
                                  groupName: expense.groupName,
                                  expenseId: expense.id,
                                  categoryId: expense.categoryId,
                                  profileId: expense.profileId,
                                  userName: userName,
                                  userPfp: userPfp,
                                  isCurrentUserGroupAdmin: isCurrentUserGroupAdmin,
                                  isGroupView: true,
                                  isRecurring: expense.isRecurring,
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Divider(color: AppColors.containerBorder),
                      const SizedBox(height: 16),
                    ],

                    // Non-Recurring Expenses Grouped by Date
                    ...groupedExpenses.entries.map((entry) {
                      final dateLabel = entry.key;
                      final dayExpenses = entry.value;

                      return Column(
                        children: [
                          AppContainer(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                                  child: Text(
                                    dateLabel,
                                    style: AppTypography.containerTitle,
                                  ),
                                ),

                                ...dayExpenses.map(
                                      (expense) {
                                    return ExpenseItem(
                                      categoryColor: expense.categoryColor,
                                      categoryIcon: expense.categoryIcon,
                                      categoryName: expense.categoryName,
                                      title: expense.title,
                                      amount: expense.amount,
                                      purchaseDate: expense.purchaseDate,
                                      description: expense.description,
                                      groupName: expense.groupName,
                                      expenseId: expense.id,
                                      categoryId: expense.categoryId,
                                      profileId: expense.profileId,
                                      userName: userName,
                                      userPfp: userPfp,
                                      isCurrentUserGroupAdmin: isCurrentUserGroupAdmin,
                                      isGroupView: true,
                                      isRecurring: expense.isRecurring,
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      );
                    }),
                  ] else
                    StatusContainer(
                      icon: LucideIcons.sparkles,
                      title: "Niente da vedere qui",
                      description: "O $userName non ha speso un centesimo, o sta nascondendo le ricevute.",
                    ),
                ],
              );
            },
            loading: () => const Center(
              child: CircularProgressIndicator(),
            ),
            error: (error, stackTrace) => Center(
              child: Text('Error: $error'),
            ),
          ),
        ),
      ),
    );
  }
}