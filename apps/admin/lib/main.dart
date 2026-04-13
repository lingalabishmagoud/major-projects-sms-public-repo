import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:appwrite/appwrite.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'features/auth/login_screen.dart';
import 'features/shell/admin_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: AdminApp()));
}

class AdminApp extends ConsumerWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Admin App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppTheme.adminPrimary,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: AppTheme.backgroundDark,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends ConsumerStatefulWidget {
  const AuthGate({super.key});

  @override
  ConsumerState<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends ConsumerState<AuthGate> {

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final authService = ref.read(authServiceProvider);
    bool isValid = false;

    final loggedIn = await authService.isLoggedIn;
    if (loggedIn) {
      final user = await authService.getCurrentUser();
      if (user != null) {
        try {
          final client = Client()
              .setEndpoint(AppwriteConstants.endpoint)
              .setProject(AppwriteConstants.projectId);
          final databases = Databases(client);

          final profile = await databases.getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.profilesCollection,
            documentId: user.$id,
          );

          if (profile.data['role'] == 'admin') {
            isValid = true;
          } else {
            await authService.signOut();
          }
        } catch (e) {
          await authService.signOut();
        }
      } else {
        await authService.signOut();
      }
    }

    if (mounted) ref.read(authStateProvider.notifier).state = isValid;
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = ref.watch(authStateProvider);
    if (isLoggedIn == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return isLoggedIn ? const AdminShell() : const LoginScreen();
  }
}
