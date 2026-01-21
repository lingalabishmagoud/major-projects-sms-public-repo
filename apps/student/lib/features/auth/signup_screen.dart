import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class StudentSignupScreen extends ConsumerStatefulWidget {
  const StudentSignupScreen({super.key});

  @override
  ConsumerState<StudentSignupScreen> createState() => _StudentSignupScreenState();
}

class _StudentSignupScreenState extends ConsumerState<StudentSignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _enrollmentController = TextEditingController();
  bool _isLoading = false;

  Future<void> _handleSignup() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    final authService = ref.read(authServiceProvider);

    try {
      await authService.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        role: 'student',
        fullName: _nameController.text.trim(),
        additionalMetadata: {
          'enrollment_no': _enrollmentController.text.trim(),
        },
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account created! Please log in.')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                   // Header
                  Icon(Icons.school, size: 64, color: AppTheme.studentPrimary),
                  const SizedBox(height: 24),
                  Text(
                    'Create Student Account',
                    style: AppTheme.displayLarge.copyWith(color: AppTheme.studentPrimary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Join your digital campus today',
                    style: AppTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 48),

                  // Fields
                  TextFormField(
                    controller: _nameController,
                    decoration: AppTheme.inputDecoration(
                      AppTheme.studentPrimary,
                      prefixIcon: Icons.person_outline,
                      hintText: 'Full Name',
                    ),
                    validator: (v) => v?.isNotEmpty == true ? null : 'Name is required',
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _enrollmentController,
                    decoration: AppTheme.inputDecoration(
                      AppTheme.studentPrimary,
                      prefixIcon: Icons.badge_outlined,
                      hintText: 'Enrollment Number (e.g., STU-2026-X)',
                    ),
                    validator: (v) => v?.isNotEmpty == true ? null : 'Required',
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: AppTheme.inputDecoration(
                      AppTheme.studentPrimary,
                      prefixIcon: Icons.email_outlined,
                      hintText: 'Email Address',
                    ),
                    validator: (v) => v?.contains('@') == true ? null : 'Valid email required',
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: AppTheme.inputDecoration(
                      AppTheme.studentPrimary,
                      prefixIcon: Icons.lock_outline,
                      hintText: 'Password',
                    ),
                    validator: (v) => (v?.length ?? 0) >= 6 ? null : 'Min 6 chars',
                  ),
                  const SizedBox(height: 32),

                  // Action
                  GradientButton(
                    onPressed: _handleSignup,
                    text: 'Sign Up',
                    gradient: AppTheme.studentGradient,
                    isLoading: _isLoading,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Already have an account? ', style: AppTheme.bodyMedium),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Log In', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
