import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class AddUserPage extends ConsumerStatefulWidget {
  const AddUserPage({super.key});

  @override
  ConsumerState<AddUserPage> createState() => _AddUserPageState();
}

class _AddUserPageState extends ConsumerState<AddUserPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String _role = 'student';
  bool _isLoading = false;

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);
    
    try {
      final repository = ref.read(adminRepositoryProvider);
      await repository.createUser(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        role: _role,
        fullName: _nameController.text.trim(),
      );
      
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Account successfully created.'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create account: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Add New User', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppTheme.adminGradient,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Create Credentials',
                style: AppTheme.titleLarge.copyWith(color: AppTheme.adminPrimary),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _nameController,
                style: const TextStyle(color: Colors.white),
                decoration: AppTheme.inputDecoration(
                  AppTheme.adminPrimary,
                  hintText: 'Full Name',
                  prefixIcon: Icons.person_outline,
                ),
                validator: (v) => v?.trim().isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(color: Colors.white),
                decoration: AppTheme.inputDecoration(
                  AppTheme.adminPrimary,
                  hintText: 'Email Address',
                  prefixIcon: Icons.email_outlined,
                ),
                validator: (v) => v?.contains('@') == true ? null : 'Invalid email',
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _role,
                dropdownColor: AppTheme.backgroundDark,
                style: const TextStyle(color: Colors.white),
                items: const [
                  DropdownMenuItem(value: 'student', child: Text('Student')),
                  DropdownMenuItem(value: 'teacher', child: Text('Teacher')),
                  DropdownMenuItem(value: 'admin', child: Text('Administrator')),
                ],
                onChanged: (v) => setState(() => _role = v!),
                decoration: AppTheme.inputDecoration(
                  AppTheme.adminPrimary,
                  prefixIcon: Icons.shield_outlined,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                style: const TextStyle(color: Colors.white),
                decoration: AppTheme.inputDecoration(
                  AppTheme.adminPrimary,
                  hintText: 'Temporary Password',
                  prefixIcon: Icons.lock_outline,
                ),
                validator: (v) => v != null && v.length >= 8 ? null : 'Min 8 characters',
              ),
              const SizedBox(height: 32),
              GradientButton(
                onPressed: _isLoading ? () {} : _submit,
                text: 'Create User Profile',
                gradient: AppTheme.adminGradient,
                isLoading: _isLoading,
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
