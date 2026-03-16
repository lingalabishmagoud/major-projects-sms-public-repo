import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as appwrite_models;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/src/config/appwrite_constants.dart';

// ─── Appwrite Client Provider ───────────────────────────────────────────────
final appwriteClientProvider = Provider<Client>((ref) {
  return Client()
      .setEndpoint(AppwriteConstants.endpoint)
      .setProject(AppwriteConstants.projectId);
});

// ─── Appwrite Service Providers ─────────────────────────────────────────────
final appwriteAccountProvider = Provider<Account>((ref) {
  return Account(ref.watch(appwriteClientProvider));
});

final appwriteDatabasesProvider = Provider<Databases>((ref) {
  return Databases(ref.watch(appwriteClientProvider));
});

final appwriteStorageProvider = Provider<Storage>((ref) {
  return Storage(ref.watch(appwriteClientProvider));
});

// ─── Auth Service ────────────────────────────────────────────────────────────
class AuthService {
  final Account _account;

  AuthService(this._account);

  /// Sign in with email and password.
  Future<appwrite_models.Session> signIn({
    required String email,
    required String password,
  }) async {
    return await _account.createEmailPasswordSession(
      email: email,
      password: password,
    );
  }

  /// Request a 6-digit OTP for passwordless login
  Future<appwrite_models.Token> sendOtp({required String email}) async {
    return await _account.createEmailToken(
      userId: ID.unique(), 
      email: email,
    );
  }

  /// Verify the 6-digit OTP to log in
  Future<appwrite_models.Session> loginWithOtp({
    required String userId,
    required String secret,
  }) async {
    return await _account.createSession(
      userId: userId,
      secret: secret,
    );
  }

  /// Sign up a new user. 
  /// Note: Appwrite does not accept metadata at sign-up via client SDK.
  /// Profile creation should be handled separately after sign-up.
  Future<appwrite_models.User> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    return await _account.create(
      userId: ID.unique(),
      email: email,
      password: password,
      name: fullName,
    );
  }

  /// Sign out the current session.
  Future<void> signOut() async {
    try {
      await _account.deleteSession(sessionId: 'current');
    } catch (_) {}
  }

  /// Send email verification link
  Future<appwrite_models.Token> sendVerification({required String url}) async {
    return await _account.createVerification(url: url);
  }

  /// Get the current logged-in user. Returns null if not logged in.
  Future<appwrite_models.User?> getCurrentUser() async {
    try {
      return await _account.get();
    } on AppwriteException catch (e) {
      if (e.code == 401) return null;
      rethrow;
    }
  }

  /// Update the current user's full name
  Future<void> updateName(String name) async {
    await _account.updateName(name: name);
  }

  /// Set / update the current user's password
  Future<void> updatePassword(String newPassword) async {
    await _account.updatePassword(password: newPassword);
  }

  /// Send a password-recovery email. The [url] is where app will handle the reset.
  Future<void> sendPasswordRecovery({required String email, required String url}) async {
    await _account.createRecovery(email: email, url: url);
  }

  /// Confirm the recovery and set the new password.
  Future<void> confirmPasswordRecovery({
    required String userId,
    required String secret,
    required String newPassword,
  }) async {
    await _account.updateRecovery(
      userId: userId,
      secret: secret,
      password: newPassword,
    );
  }

  /// Check if a user is currently logged in.
  Future<bool> get isLoggedIn async {
    final user = await getCurrentUser();
    return user != null;
  }
}

// ─── Auth Service Provider ────────────────────────────────────────────────────
final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(ref.watch(appwriteAccountProvider));
});

// ─── Current User Provider (async) ───────────────────────────────────────────
final currentUserProvider = FutureProvider<appwrite_models.User?>((ref) async {
  return ref.watch(authServiceProvider).getCurrentUser();
});
