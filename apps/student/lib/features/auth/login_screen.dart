import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:appwrite/appwrite.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'signup_screen.dart';
import '../shell/student_shell.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _otpController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;

  // OTP mode
  bool _isOtpMode = false;
  bool _otpSent = false;
  String? _otpUserId;

  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _isOtpMode = _tabController.index == 1;
        _otpSent = false;
        _otpController.clear();
      });
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _otpController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  // ── Password Login ──────────────────────────────────────────────────────────
  Future<void> _loginWithPassword() async {
    if (_emailController.text.trim().isEmpty || _passwordController.text.trim().isEmpty) {
      _showDialog('Missing Fields', 'Please enter your email and password.');
      return;
    }
    setState(() => _isLoading = true);
    final authService = ref.read(authServiceProvider);
    try {
      await authService.signOut();
      await authService.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      await _proceed(authService);
    } on AppwriteException catch (e) {
      _showDialog('Login Failed', e.message ?? 'Incorrect email or password.');
    } catch (e) {
      _showDialog('Error', e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Send OTP ────────────────────────────────────────────────────────────────
  Future<void> _sendOtp() async {
    if (_emailController.text.trim().isEmpty) {
      _showDialog('Email Required', 'Please enter your email address.');
      return;
    }
    setState(() => _isLoading = true);
    final authService = ref.read(authServiceProvider);
    try {
      await authService.signOut();
      final token = await authService.sendOtp(email: _emailController.text.trim());
      setState(() {
        _otpSent = true;
        _otpUserId = token.userId;
      });
    } on AppwriteException catch (e) {
      _showDialog('Failed to Send OTP', e.message ?? 'Unknown error.');
    } catch (e) {
      _showDialog('Error', 'An unexpected error occurred.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Verify OTP ──────────────────────────────────────────────────────────────
  Future<void> _verifyOtp() async {
    if (_otpController.text.trim().isEmpty || _otpUserId == null) {
      _showDialog('OTP Required', 'Please enter the 6-digit code from your email.');
      return;
    }
    setState(() => _isLoading = true);
    final authService = ref.read(authServiceProvider);
    try {
      await authService.loginWithOtp(userId: _otpUserId!, secret: _otpController.text.trim());
      await _proceed(authService);
    } on AppwriteException catch (e) {
      _showDialog('Invalid OTP', e.message ?? 'The code is incorrect or expired.');
    } catch (e) {
      _showDialog('Error', e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Common post-login validation ────────────────────────────────────────────
  Future<void> _proceed(AuthService authService) async {
    final user = await authService.getCurrentUser();
    if (user == null) {
      _showDialog('Error', 'Session lost. Please try again.');
      return;
    }

    final client = Client()
        .setEndpoint(AppwriteConstants.endpoint)
        .setProject(AppwriteConstants.projectId);
    final databases = Databases(client);

    // Sync email verification to profile if now verified
    if (user.emailVerification) {
      try {
        await databases.updateDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.profilesCollection,
          documentId: user.$id,
          data: {'is_email_verified': true},
        );
      } catch (_) {}
    }

    try {
      final profile = await databases.getDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        documentId: user.$id,
      );

      // Verify Role
      if (profile.data['role'] != 'student') {
        await authService.signOut();
        if (mounted) {
          _showDialog('Access Denied', 'This app is strictly for Students. Please use the appropriate app for your role.');
        }
        return;
      }

      if (profile.data['is_active'] != true) {
        await authService.signOut();
        if (mounted) {
          _showDialog(
            'Account Pending Approval',
            'Your account is pending admin approval.\n\nYou will be able to log in once the admin reviews and approves your details.',
          );
        }
        return;
      }
    } catch (e) {
      await authService.signOut();
      if (mounted) {
        _showDialog('Error', 'Unable to verify your account status. Please contact support.');
      }
      return;
    }

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const StudentShell()),
      );
    }
  }

  // ── Forgot Password ─────────────────────────────────────────────────────────
  void _showForgotPassword() {
    final emailCtrl = TextEditingController();
    bool sending = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1E1E2E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.lock_reset, color: AppTheme.neonCyan, size: 26),
              SizedBox(width: 10),
              Text('Reset Password', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter your registered email address. We will send you a link to reset your password.',
                style: TextStyle(color: Colors.white60, fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.05),
                  prefixIcon: const Icon(Icons.email_outlined, color: Colors.white54),
                  hintText: 'Email Address',
                  hintStyle: const TextStyle(color: Colors.white30),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.white10)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.neonCyan)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.neonCyan,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: sending
                  ? null
                  : () async {
                      final email = emailCtrl.text.trim();
                      if (email.isEmpty) return;
                      setDialogState(() => sending = true);
                      try {
                        final authService = ref.read(authServiceProvider);
                        final base = Uri.base;
                        final recoveryUrl = '${base.scheme}://${base.host}:${base.port}/reset-password';
                        await authService.sendPasswordRecovery(email: email, url: recoveryUrl);
                        Navigator.pop(ctx);
                        _showDialog(
                          'Email Sent!',
                          'A password reset link has been sent to $email.\nPlease check your inbox and follow the instructions.',
                          isInfo: true,
                        );
                      } on AppwriteException catch (e) {
                        setDialogState(() => sending = false);
                        Navigator.pop(ctx);
                        _showDialog('Failed', e.message ?? 'Could not send recovery email.');
                      } catch (e) {
                        setDialogState(() => sending = false);
                        Navigator.pop(ctx);
                        _showDialog('Error', 'An unexpected error occurred.');
                      }
                    },
              child: sending
                  ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Send Reset Link'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              child: GlassContainer(
                opacity: 0.1,
                padding: const EdgeInsets.all(20),
                borderRadius: BorderRadius.circular(30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Logo + Title
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white10),
                      child: const Icon(Icons.school, size: 56, color: AppTheme.neonCyan),
                    ),
                    const SizedBox(height: 20),
                    Text('Welcome Back!', style: AppTheme.displayLarge.copyWith(fontSize: 26), textAlign: TextAlign.center),
                    const SizedBox(height: 4),
                    Text('Login to your student portal.', style: AppTheme.bodyMedium.copyWith(color: Colors.white60), textAlign: TextAlign.center),
                    const SizedBox(height: 24),

                    // Tab selector — Password / OTP
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: TabBar(
                        controller: _tabController,
                        indicator: BoxDecoration(
                          gradient: const LinearGradient(colors: [AppTheme.neonCyan, Colors.blueAccent]),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        dividerColor: Colors.transparent,
                        labelColor: Colors.white,
                        unselectedLabelColor: Colors.white38,
                        labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        tabs: const [
                          Tab(text: 'Password'),
                          Tab(text: 'Login with OTP'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Email field (shared)
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      style: const TextStyle(color: Colors.white),
                      enabled: !_otpSent,
                      decoration: _inputDeco('Email Address', Icons.email_outlined),
                    ),
                    const SizedBox(height: 14),

                    // Password tab contents
                    if (!_isOtpMode) ...[
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        style: const TextStyle(color: Colors.white),
                        decoration: _inputDeco('Password', Icons.lock_outline).copyWith(
                          suffixIcon: IconButton(
                            icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: Colors.white54),
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _showForgotPassword,
                          child: const Text('Forgot Password?', style: TextStyle(color: Colors.white54, fontSize: 13)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _bigButton('LOGIN', Icons.login, _loginWithPassword),
                    ],

                    // OTP tab contents
                    if (_isOtpMode) ...[
                      if (!_otpSent) ...[
                        const SizedBox(height: 8),
                        _bigButton('SEND OTP', Icons.send_outlined, _sendOtp),
                      ] else ...[
                        // Email lock row
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppTheme.neonCyan.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.neonCyan.withOpacity(0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.check_circle, color: AppTheme.neonCyan, size: 18),
                              const SizedBox(width: 8),
                              Expanded(child: Text('OTP sent to: ${_emailController.text.trim()}', style: const TextStyle(color: Colors.white70, fontSize: 12), overflow: TextOverflow.ellipsis)),
                              GestureDetector(
                                onTap: () => setState(() {
                                  _otpSent = false;
                                  _otpController.clear();
                                }),
                                child: const Text('Change', style: TextStyle(color: AppTheme.neonCyan, fontSize: 12)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _otpController,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          style: const TextStyle(color: Colors.white, fontSize: 24, letterSpacing: 10, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                          decoration: _inputDeco('• • • • • •', Icons.pin_outlined).copyWith(counterText: ''),
                        ),
                        const SizedBox(height: 14),
                        _bigButton('VERIFY & LOGIN', Icons.verified_user_outlined, _verifyOtp),
                        const SizedBox(height: 8),
                        Center(
                          child: TextButton(
                            onPressed: _isLoading ? null : _sendOtp,
                            child: const Text('Resend OTP', style: TextStyle(color: Colors.white54, decoration: TextDecoration.underline)),
                          ),
                        ),
                      ],
                    ],

                    const SizedBox(height: 20),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text("Don't have an account?", style: AppTheme.bodyMedium.copyWith(color: Colors.white54)),
                        TextButton(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentSignupScreen())),
                          child: const Text('Create Account', style: TextStyle(color: AppTheme.neonGreen, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_isLoading)
            Container(
              color: Colors.black45,
              child: const Center(child: CircularProgressIndicator(color: AppTheme.neonCyan)),
            ),
        ],
      ),
    );
  }

  Widget _bigButton(String label, IconData icon, VoidCallback onTap) {
    return SpringButton(
      onTap: _isLoading ? () {} : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [AppTheme.neonCyan, Colors.blueAccent]),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: AppTheme.neonCyan.withOpacity(0.35), blurRadius: 18, offset: const Offset(0, 4))],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDeco(String hint, IconData icon) {
    return InputDecoration(
      filled: true,
      fillColor: Colors.white.withOpacity(0.05),
      prefixIcon: Icon(icon, color: Colors.white54),
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white30),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.white10)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppTheme.neonCyan)),
    );
  }

  void _showDialog(String title, String message, {bool isInfo = false}) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(
              isInfo ? Icons.info_outline : Icons.error_outline,
              color: isInfo ? AppTheme.neonCyan : Colors.redAccent,
              size: 26,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18))),
          ],
        ),
        content: Text(message, style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('OK', style: TextStyle(color: isInfo ? AppTheme.neonCyan : Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ],
      ),
    );
  }
}
