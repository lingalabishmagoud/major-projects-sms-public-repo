import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:appwrite/appwrite.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'features/auth/login_screen.dart';
import 'features/mydesk/local_todo_service.dart';
import 'features/shell/student_shell.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalDataService.init(navigatorKey: navigatorKey);
  runApp(const ProviderScope(child: StudentApp()));
}

class StudentApp extends ConsumerWidget {
  const StudentApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Student App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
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
    _handleVerificationDeepLink().then((_) {
      _checkSession();
    });
  }

  Future<void> _handleVerificationDeepLink() async {
    try {
      final uri = Uri.base;
      final fullUrl = uri.toString();
      final isVerifyLink = uri.path.contains('/verify') || fullUrl.contains('/verify');
      
      if (isVerifyLink) {
        final userId = uri.queryParameters['userId'];
        final secret = uri.queryParameters['secret'];
        if (userId != null && secret != null) {
          final client = Client()
            .setEndpoint(AppwriteConstants.endpoint)
            .setProject(AppwriteConstants.projectId);

          final account = Account(client);
          await account.updateVerification(userId: userId, secret: secret);

          final databases = Databases(client);
          try {
            await databases.updateDocument(
              databaseId: AppwriteConstants.databaseId,
              collectionId: AppwriteConstants.profilesCollection,
              documentId: userId,
              data: {'is_email_verified': true},
            );
          } catch (_) {}

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('✅ Email Verified Successfully! Please wait for admin approval.'),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 5),
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Verification Failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _checkSession() async {
    final authService = ref.read(authServiceProvider);
    final loggedIn = await authService.isLoggedIn;
    if (mounted) ref.read(authStateProvider.notifier).state = loggedIn;
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = ref.watch(authStateProvider);
    if (isLoggedIn == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return isLoggedIn ? const StudentShell() : const LoginScreen();
  }
}
