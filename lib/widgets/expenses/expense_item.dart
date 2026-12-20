import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:influx/global.dart';
import '../../theme.dart';
import 'expense_type_helpers.dart';
import 'expense_detail_sheet.dart';

class ExpenseItem extends StatelessWidget {
  final String expenseId;
  final String categoryId;
  final String categoryIcon;
  final String categoryColor;
  final String categoryName;
  final String title;
  final double amount;
  final DateTime purchaseDate;
  final String? description;
  final String? groupName;
  final String? userName;
  final String? userPfp;
  final String? profileId;
  final bool? isCurrentUserGroupAdmin;
  final bool isGroupView;
  final bool isRecurring;

  // Optional swipe action callbacks
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;

  const ExpenseItem({
    super.key,
    required this.categoryIcon,
    required this.categoryColor,
    required this.categoryName,
    required this.title,
    required this.amount,
    required this.purchaseDate,
    this.description,
    required this.groupName,
    required this.expenseId,
    required this.categoryId,
    this.userName,
    this.userPfp,
    this.profileId,
    this.isCurrentUserGroupAdmin,
    required this.isGroupView,
    required this.isRecurring,
    this.onDelete,
    this.onEdit,
  });

  void _navigateToDetail(BuildContext context) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ExpenseDetailSheet(
        expenseId: expenseId,
        categoryIcon: categoryIcon,
        categoryColor: categoryColor,
        categoryName: categoryName,
        title: title,
        amount: amount,
        purchaseDate: purchaseDate,
        description: description,
        groupName: groupName,
        expenseUserName: userName,
        expenseUserPfp: userPfp,
        expenseUserId: profileId,
        isCurrentUserGroupAdmin: isCurrentUserGroupAdmin,
        isGroupView: isGroupView,
        isRecurring: isRecurring,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(16);
    final parsedColor = Color(int.parse(categoryColor, radix: 16));

    final item = Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: borderRadius,
        onTap: () => _navigateToDetail(context),
        child: SizedBox(
          height: 80,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: parsedColor.withAlpha(10),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: parsedColor,
                          width: .5,
                        ),
                      ),
                      child: Icon(
                        getIconFromName(categoryIcon),
                        color: parsedColor,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: AppTypography.expenseTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            categoryName,
                            style: AppTypography.expenseDescription,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Text(
                '${amount.toStringAsFixed(2)}$currency',
                style: AppTypography.expenseTitle,
              ),
            ],
          ),
        ),
      ),
    );

    // Wrap with Dismissible if swipe callbacks are provided
    if (onDelete != null || onEdit != null) {
      return Dismissible(
        key: ValueKey(expenseId),
        direction: DismissDirection.horizontal,
        confirmDismiss: (direction) async {
          HapticFeedback.selectionClick();
          if (direction == DismissDirection.startToEnd && onEdit != null) {
            // Swipe right = edit
            onEdit!();
            return false; // Don't actually dismiss
          } else if (direction == DismissDirection.endToStart && onDelete != null) {
            // Swipe left = delete
            return true;
          }
          return false;
        },
        onDismissed: (direction) {
          if (direction == DismissDirection.endToStart) {
            onDelete?.call();
          }
        },
        background: // Swipe left (delete) background
            Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          decoration: BoxDecoration(
            color: Colors.red.withValues(alpha: 0.8),
            borderRadius: borderRadius,
          ),
          child: const Icon(
            Icons.delete_outline,
            color: Colors.white,
            size: 28,
          ),
        ),
        secondaryBackground: // Swipe right (edit) background
            Container(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.only(left: 24),
          decoration: BoxDecoration(
            color: AppColors.purple.withValues(alpha: 0.8),
            borderRadius: borderRadius,
          ),
          child: const Icon(
            Icons.edit_outlined,
            color: Colors.white,
            size: 28,
          ),
        ),
        child: item,
      );
    }

    return item;
  }
}
