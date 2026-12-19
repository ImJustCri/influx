import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Batch provider: fetches member counts for all given group IDs in a single query.
/// Returns a Map<groupId, count>.
final groupMemberCountsProvider = FutureProvider.family<Map<String, int>, List<String>>(
  (ref, groupIds) async {
    if (groupIds.isEmpty) return {};

    // Fetch all profile_group rows, then filter and count in Dart.
    // Avoids .in_() which is not available in postgrest 2.8.0.
    final response = await Supabase.instance.client
        .from('profile_group')
        .select('group_id');

    final counts = <String, int>{};
    for (final row in response as List) {
      final groupId = row['group_id'] as String;
      if (groupIds.contains(groupId)) {
        counts[groupId] = (counts[groupId] ?? 0) + 1;
      }
    }

    // Ensure all requested groupIds have an entry (0 if no members)
    for (final id in groupIds) {
      counts.putIfAbsent(id, () => 0);
    }

    return counts;
  },
);

/// Legacy single-group provider, kept for backward compatibility.
/// Prefer groupMemberCountsProvider for batch scenarios.
final groupMemberCountProvider = FutureProvider.family<int, String>((ref, groupId) async {
  final count = await Supabase.instance.client
      .from('profile_group')
      .count(CountOption.exact)
      .eq('group_id', groupId);

  return count;
});
