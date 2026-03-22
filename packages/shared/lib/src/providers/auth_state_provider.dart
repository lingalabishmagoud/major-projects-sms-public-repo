import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/src/services/auth_service.dart';

/// Global auth state across the app.
/// null = loading, true = logged in, false = logged out
final authStateProvider = StateProvider<bool?>((ref) => null);

/// Helper method to sign out and update auth state
Future<void> signOutAndClear(WidgetRef ref) async {
  await ref.read(authServiceProvider).signOut();
  ref.read(authStateProvider.notifier).state = false;
}
