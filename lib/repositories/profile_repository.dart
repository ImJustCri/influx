// lib/repositories/profile_repository.dart

import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileRepository {
  // Add 'static' here
  static Future<void> updateProfile({
    required SupabaseClient supabase,
    required String userUuid,
    required String fullName,
    String? avatarUrl,
  }) async {
    final trimmedName = fullName.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Il nome non può essere vuoto');
    }
    if (trimmedName.length > 14) {
      throw ArgumentError('Il nome deve contenere al massimo 14 caratteri');
    }

    await supabase.from('profilo').update({
      'full_name': trimmedName,
      'avatar_url': avatarUrl,
    }).eq('id', userUuid);
  }
}