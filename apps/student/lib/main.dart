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
  bool? _isLoggedIn;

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
      // Check both uri.path and the full URL string - handles hash and path routing
      final fullUrl = uri.toString();
      final isVerifyLink = uri.path.contains('/verify') || fullUrl.contains('/verify');
      
      if (isVerifyLink) {
        // Query params may be in uri.queryParameters directly for path-based URLs
        final userId = uri.queryParameters['userId'];
        final secret = uri.queryParameters['secret'];
        if (userId != null && secret != null) {
          final client = Client()
            .setEndpoint(AppwriteConstants.endpoint)
            .setProject(AppwriteConstants.projectId);

          final account = Account(client);
          // Confirm the verification natively with Appwrite
          await account.updateVerification(userId: userId, secret: secret);

          // Synchronize this verification status to our DB Profile schema
          final databases = Databases(client);
          try {
            await databases.updateDocument(
              databaseId: AppwriteConstants.databaseId,
              collectionId: AppwriteConstants.profilesCollection,
              documentId: userId,
              data: {'is_email_verified': true},
            );
          } catch (_) {
            // Profile may not exist yet if signup was incomplete
          }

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
    if (mounted) setState(() => _isLoggedIn = loggedIn);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoggedIn == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return _isLoggedIn! ? const StudentShell() : const LoginScreen();
  }
}
