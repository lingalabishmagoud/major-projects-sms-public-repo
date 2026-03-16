import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:appwrite/appwrite.dart';
import 'package:shared/src/config/appwrite_constants.dart';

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
  bool _isLoading = false;

  String? _selectedDepartment;
  String? _selectedStaffType;

  final List<Map<String, String>> _departments = [
    {'code': 'CSE', 'label': 'CSE (Computer Science & Engineering)'},
    {'code': 'DS', 'label': 'DS (Data Science)'},
    {'code': 'CS', 'label': 'CS (Cyber Security)'},
    {'code': 'AIML', 'label': 'AIML (AI & Machine Learning)'},
  ];

  final List<String> _staffTypes = ['Teaching Staff', 'Non-Teaching Staff'];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignup() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDepartment == null || _selectedStaffType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select Department and Staff Type'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isLoading = true);
    final authService = ref.read(authServiceProvider);

    try {
      final user = await authService.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        fullName: _nameController.text.trim(),
      );

      // Create teacher profile with department + staff type
      final client = Client()
          .setEndpoint(AppwriteConstants.endpoint)
          .setProject(AppwriteConstants.projectId);
      final databases = Databases(client);
      await databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        documentId: user.$id,
        data: {
          'email': _emailController.text.trim(),
          'full_name': _nameController.text.trim(),
          'role': 'teacher',
          'is_active': false, // Requires admin approval
          'department': _selectedDepartment,
          'staff_type': _selectedStaffType,
        },
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account created! Awaiting admin approval.')),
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
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: GlassContainer(
                  opacity: 0.1,
                  padding: const EdgeInsets.all(32),
                  borderRadius: BorderRadius.circular(30),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.menu_book, size: 40, color: AppTheme.teacherPrimary),
                            const SizedBox(width: 12),
                            Text(
                              'Join Faculty',
                              style: AppTheme.displayLarge.copyWith(fontSize: 28, color: Colors.white),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Manage your classes and students effortlessly',
                          style: AppTheme.bodyMedium.copyWith(color: Colors.white60),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 40),

                        // Name
                        TextFormField(
                          controller: _nameController,
                          style: const TextStyle(color: Colors.white),
                          decoration: _glassInputDecoration('Full Name', Icons.person_outline),
                          validator: (v) => v?.isNotEmpty == true ? null : 'Name is required',
                        ),
                        const SizedBox(height: 16),

                        // Email
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          style: const TextStyle(color: Colors.white),
                          decoration: _glassInputDecoration('Email Address', Icons.email_outlined),
                          validator: (v) => v?.contains('@') == true ? null : 'Valid email required',
                        ),
                        const SizedBox(height: 16),

                        // Password
                        TextFormField(
                          controller: _passwordController,
                          obscureText: true,
                          style: const TextStyle(color: Colors.white),
                          decoration: _glassInputDecoration('Password', Icons.lock_outline),
                          validator: (v) => (v?.length ?? 0) >= 6 ? null : 'Min 6 chars',
                        ),
                        const SizedBox(height: 16),

                        // Department Dropdown
                        _buildDropdownField<String>(
                          hint: 'Select Department',
                          icon: Icons.business_outlined,
                          value: _selectedDepartment,
                          items: _departments.map((d) => DropdownMenuItem(
                            value: d['code'],
                            child: Text(d['label']!, style: const TextStyle(color: Colors.white, fontSize: 13)),
                          )).toList(),
                          onChanged: (val) => setState(() => _selectedDepartment = val),
                        ),
                        const SizedBox(height: 16),

                        // Staff Type Dropdown
                        _buildDropdownField<String>(
                          hint: 'Select Staff Type',
                          icon: Icons.work_outline,
                          value: _selectedStaffType,
                          items: _staffTypes.map((s) => DropdownMenuItem(
                            value: s,
                            child: Text(s, style: const TextStyle(color: Colors.white)),
                          )).toList(),
                          onChanged: (val) => setState(() => _selectedStaffType = val),
                        ),
                        const SizedBox(height: 32),

                        // Submit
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
                            Text('Already have an account? ',
                                style: AppTheme.bodyMedium.copyWith(color: Colors.white54)),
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
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownField<T>({
    required String hint,
    required IconData icon,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white54, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<T>(
                value: value,
                hint: Text(hint, style: const TextStyle(color: Colors.white30, fontSize: 14)),
                dropdownColor: const Color(0xFF1A1A2E),
                isExpanded: true,
                icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white54),
                items: items,
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _glassInputDecoration(String hint, IconData icon) {
    return InputDecoration(
      filled: true,
      fillColor: Colors.white.withOpacity(0.05),
      prefixIcon: Icon(icon, color: Colors.white54),
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white30),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.white10)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: AppTheme.teacherPrimary)),
    );
  }
}
