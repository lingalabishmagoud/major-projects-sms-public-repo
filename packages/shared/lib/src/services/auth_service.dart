import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final supabaseProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

class AuthService {
  final SupabaseClient _supabase;

  AuthService(this._supabase);

  // Sign in with email and password
  Future<AuthResponse> signIn({required String email, required String password}) async {
    return await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  // Sign up
  Future<AuthResponse> signUp({
    required String email, 
    required String password,
    required String role,
    required String fullName,
    Map<String, dynamic>? additionalMetadata,
  }) async {
    final metadata = {
      'role': role,
      'full_name': fullName,
      if (additionalMetadata != null) ...additionalMetadata,
    };

    return await _supabase.auth.signUp(
      email: email,
      password: password,
      data: metadata,
    );
  }

  // Sign out
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  // Get current user
  User? get currentUser => _supabase.auth.currentUser;

  // Stream of auth state
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;
}

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(ref.watch(supabaseProvider));
});
