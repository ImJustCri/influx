import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Batch provider: fetches expense sums for all members of a group in a single query.
/// Returns a Map<profileId, totalAmount>.
final profileGroupExpenseSumsProvider = FutureProvider.family<
    Map<String, double>,
    ({String groupId, List<String> profileIds})
>((ref, params) async {
  if (params.profileIds.isEmpty) return {};

  final supabase = Supabase.instance.client;

  // 1. Get the active period for this group (single query)
  final periodResponse = await supabase
      .from('groupPeriod')
      .select('created_at, endDate')
      .eq('group_id', params.groupId)
      .eq('isActive', true)
      .maybeSingle();

  if (periodResponse == null) {
    return {for (final id in params.profileIds) id: 0.0};
  }

  final String createdAt = periodResponse['created_at'];
  final String endDate = periodResponse['endDate'];

  // 2. Build OR filter for profile_ids: profile_id.eq.id1,profile_id.eq.id2,...
  final orFilter = params.profileIds
      .map((id) => 'profile_id.eq.$id')
      .join(',');

  // 3. Fetch expenses for all profiles in one query
  final List<dynamic> response = await supabase
      .from('expense')
      .select('profile_id, amount')
      .eq('group_id', params.groupId)
      .or(orFilter)
      .gte('created_at', createdAt)
      .lte('created_at', endDate);

  // 4. Sum per profile in Dart
  final sums = <String, double>{
    for (final id in params.profileIds) id: 0.0,
  };

  for (final row in response) {
    final profileId = row['profile_id'] as String;
    if (!sums.containsKey(profileId)) continue;
    final amount = (row['amount'] as num?)?.toDouble() ?? 0.0;
    sums[profileId] = (sums[profileId] ?? 0.0) + amount;
  }

  return sums;
});

/// Legacy single-profile provider, kept for backward compatibility.
/// Prefer profileGroupExpenseSumsProvider for batch scenarios.
final profileGroupExpenseSumProvider = FutureProvider.family<
    double,
    ({String profileId, String groupId})
>((ref, params) async {
  final result = await ref.watch(
    profileGroupExpenseSumsProvider((
      groupId: params.groupId,
      profileIds: [params.profileId],
    )).future,
  );
  return result[params.profileId] ?? 0.0;
});
