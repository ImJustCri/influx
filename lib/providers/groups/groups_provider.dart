import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/group.dart';

final supabase = Supabase.instance.client;

final groupsProvider = FutureProvider<List<Group>>((ref) async {
  final userId = supabase.auth.currentUser?.id;
  if (userId == null) return [];

  // Only fetch groups the current user is a member of.
  // Join with profile_group to filter by membership.
  final response = await supabase
      .from('group')
      .select('*, profile_group!inner(profile_id)')
      .eq('profile_group.profile_id', userId);

  return (response as List<dynamic>)
      .map((json) => Group.fromJson(json as Map<String, dynamic>))
      .toList();
});
