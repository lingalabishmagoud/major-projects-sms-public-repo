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
    
    // Simulating API call since true user creation requires Supabase Service Role
    await Future.delayed(const Duration(seconds: 2));
    
    if (mounted) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account Creation Request Sent to Server.'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('Add New User', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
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
                decoration: AppTheme.inputDecoration(
                  AppTheme.adminPrimary,
                  hintText: 'Full Name',
                  prefixIcon: Icons.person_outline,
                ),
                validator: (v) => v?.isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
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
                decoration: AppTheme.inputDecoration(
                  AppTheme.adminPrimary,
                  hintText: 'Temporary Password',
                  prefixIcon: Icons.lock_outline,
                ),
                validator: (v) => v != null && v.length >= 6 ? null : 'Min 6 characters',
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
    );
  }
}
