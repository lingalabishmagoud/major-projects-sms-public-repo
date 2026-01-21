import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class TeacherSignupScreen extends ConsumerStatefulWidget {
  const TeacherSignupScreen({super.key});

  @override
  ConsumerState<TeacherSignupScreen> createState() => _TeacherSignupScreenState();
}

class _TeacherSignupScreenState extends ConsumerState<TeacherSignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _deptController = TextEditingController();
  bool _isLoading = false;

  Future<void> _handleSignup() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    final authService = ref.read(authServiceProvider);

    try {
      await authService.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        role: 'teacher',
        fullName: _nameController.text.trim(),
        additionalMetadata: {
          'department': _deptController.text.trim(),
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
                  Icon(Icons.menu_book, size: 64, color: AppTheme.teacherPrimary),
                  const SizedBox(height: 24),
                  Text(
                    'Join Faculty',
                    style: AppTheme.displayLarge.copyWith(color: AppTheme.teacherPrimary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Manage your classes and students effortlessly',
                    style: AppTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 48),

                  // Fields
                  TextFormField(
                    controller: _nameController,
                    decoration: AppTheme.inputDecoration(
                      AppTheme.teacherPrimary,
                      prefixIcon: Icons.person_outline,
                      hintText: 'Full Name',
                    ),
                    validator: (v) => v?.isNotEmpty == true ? null : 'Name is required',
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _deptController,
                    decoration: AppTheme.inputDecoration(
                      AppTheme.teacherPrimary,
                      prefixIcon: Icons.business_outlined,
                      hintText: 'Department (e.g., Computer Science)',
                    ),
                    validator: (v) => v?.isNotEmpty == true ? null : 'Required',
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: AppTheme.inputDecoration(
                      AppTheme.teacherPrimary,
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
                      AppTheme.teacherPrimary,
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
                    gradient: AppTheme.teacherGradient,
                    isLoading: _isLoading,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Already have an account? ', style: AppTheme.bodyMedium),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          'Log In', 
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.teacherPrimary,
                          ),
                        ),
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
