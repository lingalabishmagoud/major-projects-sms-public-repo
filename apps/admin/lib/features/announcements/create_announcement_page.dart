import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class CreateAnnouncementPage extends ConsumerStatefulWidget {
  final Map<String, dynamic>? existingAnnouncement;

  const CreateAnnouncementPage({super.key, this.existingAnnouncement});

  @override
  ConsumerState<CreateAnnouncementPage> createState() => _CreateAnnouncementPageState();
}

class _CreateAnnouncementPageState extends ConsumerState<CreateAnnouncementPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  late String _targetRole;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existingAnnouncement;
    _titleController = TextEditingController(text: e?['title'] ?? '');
    _contentController = TextEditingController(text: e?['content'] ?? '');
    _targetRole = e?['target_role'] ?? 'all';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      if (widget.existingAnnouncement == null) {
        await ref.read(adminRepositoryProvider).createAnnouncement(
          _titleController.text.trim(), 
          _contentController.text.trim(), 
          _targetRole
        );
        
        final user = await ref.read(authServiceProvider).getCurrentUser();
        // Send notification
        ref.read(notificationServiceProvider).sendNotification(
          userId: 'all_${_targetRole}s',
          title: 'New Announcement: ${_titleController.text.trim()}',
          message: _contentController.text.trim(),
          senderId: user?.$id ?? 'admin',
          senderName: 'Admin',
          type: 'announcement',
        );

      } else {
        await ref.read(adminRepositoryProvider).updateAnnouncement(
          widget.existingAnnouncement!['id'],
          _titleController.text.trim(), 
          _contentController.text.trim(), 
          _targetRole
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.existingAnnouncement == null ? 'Announcement Posted!' : 'Announcement Updated!')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: \$e'), backgroundColor: Colors.red),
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
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: GlassContainer(
                      padding: const EdgeInsets.all(20),
                      borderRadius: BorderRadius.circular(24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _titleController,
                              style: const TextStyle(color: Colors.white),
                              decoration: AppTheme.inputDecoration(
                                AppTheme.adminPrimary,
                                hintText: 'Title',
                                prefixIcon: Icons.title,
                              ).copyWith(hintStyle: const TextStyle(color: Colors.white54), fillColor: Colors.white10),
                              validator: (v) => v?.isNotEmpty == true ? null : 'Required',
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<String>(
                              value: _targetRole,
                              dropdownColor: AppTheme.backgroundDark,
                              style: const TextStyle(color: Colors.white),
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
                              ).copyWith(fillColor: Colors.white10),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _contentController,
                              style: const TextStyle(color: Colors.white),
                              maxLines: 5,
                              decoration: AppTheme.inputDecoration(
                                AppTheme.adminPrimary,
                                hintText: 'Content...',
                              ).copyWith(
                                prefixIcon: null, 
                                contentPadding: const EdgeInsets.all(16),
                                hintStyle: const TextStyle(color: Colors.white54),
                                fillColor: Colors.white10
                              ),
                              validator: (v) => v?.isNotEmpty == true ? null : 'Required',
                            ),
                            const SizedBox(height: 32),
                            GradientButton(
                              onPressed: _isLoading ? () {} : _submit,
                              text: widget.existingAnnouncement == null ? 'Post Announcement' : 'Save Changes',
                              gradient: AppTheme.adminGradient,
                              isLoading: _isLoading,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          SpringButton(
            onTap: () => Navigator.pop(context),
            child: GlassContainer(
              padding: const EdgeInsets.all(10),
              borderRadius: BorderRadius.circular(12),
              child: const Icon(Icons.arrow_back, color: Colors.white),
            ),
          ),
          const SizedBox(width: 16),
          Text(widget.existingAnnouncement == null ? 'New Announcement' : 'Edit Announcement', style: AppTheme.titleLarge),
        ],
      ),
    );
  }
}
