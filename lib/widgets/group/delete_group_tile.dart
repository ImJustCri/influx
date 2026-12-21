import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../providers/groups/group_member_count_provider.dart';
import '../../providers/groups/groups_provider.dart';
import '../settings_tile.dart';

class DeleteGroupTile extends ConsumerStatefulWidget {
  final String groupId;
  final String groupName;
  final VoidCallback onDeleted;

  const DeleteGroupTile({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.onDeleted,
  });

  @override
  ConsumerState<DeleteGroupTile> createState() => _DeleteGroupTileState();
}

class _DeleteGroupTileState extends ConsumerState<DeleteGroupTile> {
  bool _isLoading = false;

  Future<void> _deleteGroup() async {
    if (_isLoading) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Elimina gruppo'),
        content: Text(
          'Vuoi eliminare definitivamente ${widget.groupName}? Questa azione non può essere annullata.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annulla'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            child: const Text('Elimina'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() => _isLoading = true);

    try {
      await Supabase.instance.client.rpc(
        'delete_group_as_owner',
        params: {'p_group_id': widget.groupId},
      );

      ref.invalidate(groupsProvider);
      ref.invalidate(groupMemberCountProvider(widget.groupId));

      if (!mounted) return;
      widget.onDeleted();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore durante l\'eliminazione: $error')),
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
      icon: LucideIcons.trash,
      title: _isLoading ? 'Eliminazione...' : 'Elimina gruppo',
      iconColor: Colors.redAccent,
      textColor: Colors.redAccent,
      onTap: _deleteGroup,
    );
  }
}
