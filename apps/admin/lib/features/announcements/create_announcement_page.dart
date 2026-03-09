import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class CreateAnnouncementPage extends ConsumerStatefulWidget {
  const CreateAnnouncementPage({super.key});

  @override
  ConsumerState<CreateAnnouncementPage> createState() => _CreateAnnouncementPageState();
}

class _CreateAnnouncementPageState extends ConsumerState<CreateAnnouncementPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  String _targetRole = 'all';
  bool _isLoading = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await ref.read(adminRepositoryProvider).createAnnouncement(
        _titleController.text.trim(), 
        _contentController.text.trim(), 
        _targetRole
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Announcement Posted!')),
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
      appBar: AppBar(
        title: const Text('New Announcement'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: AppTheme.inputDecoration(
                  AppTheme.adminPrimary,
                  hintText: 'Title',
                  prefixIcon: Icons.title,
                ),
                validator: (v) => v?.isNotEmpty == true ? null : 'Required',
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _targetRole,
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('All Users')),
                  DropdownMenuItem(value: 'student', child: Text('Students Only')),
                  DropdownMenuItem(value: 'class', child: Text('Specific Class Only')),
                  DropdownMenuItem(value: 'teacher', child: Text('Teachers Only')),
                ],
                onChanged: (v) => setState(() => _targetRole = v!),
                decoration: AppTheme.inputDecoration(
                  AppTheme.adminPrimary,
                  prefixIcon: Icons.people_outline,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _contentController,
                maxLines: 5,
                decoration: AppTheme.inputDecoration(
                  AppTheme.adminPrimary,
                  hintText: 'Content...',
                ).copyWith(prefixIcon: null, contentPadding: const EdgeInsets.all(16)),
                validator: (v) => v?.isNotEmpty == true ? null : 'Required',
              ),
              const SizedBox(height: 32),
              GradientButton(
                onPressed: _isLoading ? () {} : _submit,
                text: 'Post Announcement',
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
