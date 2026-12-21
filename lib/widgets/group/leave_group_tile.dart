import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../providers/expenses/profile_group_expense_sum_profile.dart';
import '../../providers/expenses/total_expenses_provider.dart';
import '../../providers/groups/group_member_count_provider.dart';
import '../../providers/groups/group_members_provider.dart';
import '../../providers/groups/groups_provider.dart';
import '../../providers/periods/group_period_providers.dart';
import '../settings_tile.dart';

class LeaveGroupTile extends ConsumerStatefulWidget {
  final String groupId;
  final String groupName;
  final VoidCallback onLeft;

  const LeaveGroupTile({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.onLeft,
  });

  @override
  ConsumerState<LeaveGroupTile> createState() => _LeaveGroupTileState();
}

class _LeaveGroupTileState extends ConsumerState<LeaveGroupTile> {
  bool _isLoading = false;

  Future<void> _leaveGroup() async {
    if (_isLoading) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Abbandona gruppo'),
        content: Text(
          'Vuoi abbandonare ${widget.groupName}? Il budget totale verrà ridotto della tua quota, mentre le spese già registrate resteranno nel gruppo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annulla'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            child: const Text('Abbandona'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() => _isLoading = true);

    try {
      await Supabase.instance.client.rpc(
        'leave_group',
        params: {'p_group_id': widget.groupId},
      );

      ref.invalidate(groupsProvider);
      ref.invalidate(groupMemberCountProvider(widget.groupId));
      ref.invalidate(fetchGroupMembersProvider(widget.groupId));
      ref.invalidate(activeGroupPeriodProvider(widget.groupId));
      ref.invalidate(totalGroupExpensesProvider(widget.groupId));
      ref.invalidate(profileGroupExpenseSumsProvider);

      if (!mounted) return;
      widget.onLeft();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore durante l\'uscita dal gruppo: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SettingsTile(
      icon: LucideIcons.door_open,
      title: _isLoading ? 'Uscita dal gruppo...' : 'Abbandona gruppo',
      iconColor: Colors.redAccent,
      textColor: Colors.redAccent,
      onTap: _leaveGroup,
    );
  }
}
