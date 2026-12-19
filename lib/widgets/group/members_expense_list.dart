import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/expenses/profile_group_expense_sum_profile.dart';
import 'group_member_expense_tile.dart';
import '../../models/group_member.dart';

class MembersExpenseList extends ConsumerWidget {
  final List<GroupMember> members;
  final String groupId;
  final double perCapitaBudget;
  final String groupName;
  final bool isCurrentUserGroupAdmin;

  const MembersExpenseList({
    super.key,
    required this.members,
    required this.groupId,
    required this.perCapitaBudget,
    required this.groupName,
    required this.isCurrentUserGroupAdmin,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileIds = members.map((m) => m.id).toList();
    final sumsAsync = ref.watch(
      profileGroupExpenseSumsProvider((
        groupId: groupId,
        profileIds: profileIds,
      )),
    );

    final sums = sumsAsync.maybeWhen(
      data: (s) => s,
      orElse: () => <String, double>{},
    );

    // Use Column instead of ListView since group member lists are small.
    // This avoids shrinkWrap + NeverScrollableScrollPhysics inside a ScrollView.
    return Column(
      children: [
        for (var i = 0; i < members.length; i++) ...[
          if (i > 0) const SizedBox(height: 0),
          _buildMemberTile(members[i], sums),
        ],
      ],
    );
  }

  Widget _buildMemberTile(GroupMember member, Map<String, double> sums) {
    final totalExpense = sums[member.id];

    return GroupMemberExpenseTile(
      groupId: groupId,
      memberId: member.id,
      memberName: member.name,
      amount: totalExpense ?? 0,
      avatarImageUrl: member.avatarImageUrl,
      progressValue: totalExpense != null && perCapitaBudget > 0
          ? totalExpense / perCapitaBudget
          : 0,
      backgroundColor: member.backgroundColor,
      valueColor: member.valueColor,
      groupName: groupName,
      isCurrentUserGroupAdmin: isCurrentUserGroupAdmin,
    );
  }
}
