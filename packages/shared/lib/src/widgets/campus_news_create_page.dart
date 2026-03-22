import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared.dart';
import '../services/campus_news_service.dart';

class CampusNewsCreatePage extends ConsumerStatefulWidget {
  const CampusNewsCreatePage({super.key});

  @override
  ConsumerState<CampusNewsCreatePage> createState() => _CampusNewsCreatePageState();
}

class _CampusNewsCreatePageState extends ConsumerState<CampusNewsCreatePage> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _imgUrlController = TextEditingController();
  bool _isSaving = false;

  Future<void> _submitNews() async {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();
    if (title.isEmpty || content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Title and content are required!')));
      return;
    }

    setState(() => _isSaving = true);

    try {
      final user = ref.read(currentUserProvider).value;
      if (user == null) throw Exception('No user logged in.');

      // Fetch additional user info based on role
      final client = Client()
          .setEndpoint(AppwriteConstants.endpoint)
          .setProject(AppwriteConstants.projectId);
      final db = Databases(client);

      String branch = '';
      String year = '';
      String semester = '';
      String rollNumber = '';
      String department = '';

      final String role = user.prefs.data['role'] ?? 'student';

      if (role == 'student') {
        final profileRes = await db.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.profilesCollection,
          queries: [Query.equal('user_id', user.$id), Query.limit(1)],
        );
        if (profileRes.documents.isNotEmpty) {
          final pData = profileRes.documents.first.data;
          rollNumber = pData['roll_number'] ?? '';
          final classId = pData['class_id'];
          if (classId != null && classId.toString().isNotEmpty) {
            try {
              final classRes = await db.getDocument(
                databaseId: AppwriteConstants.databaseId,
                collectionId: AppwriteConstants.classesCollection,
                documentId: classId,
              );
              branch = classRes.data['branch'] ?? '';
              year = classRes.data['year'] ?? '';
              semester = classRes.data['semester'] ?? '';
            } catch (_) {}
          }
        }
      } else if (role == 'teacher') {
        final teacherRes = await db.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.teachersCollection,
          queries: [Query.equal('user_id', user.$id), Query.limit(1)],
        );
        if (teacherRes.documents.isNotEmpty) {
           department = teacherRes.documents.first.data['department'] ?? '';
        }
      }

      final newsData = {
        'title': title,
        'description': content,
        'image_url': ImageUtils.formatImageUrl(_imgUrlController.text.trim()),
        'poster_id': user.$id,
        'poster_name': user.name,
        'poster_role': role,
        'roll_number': rollNumber,
        'branch': branch,
        'year': year,
        'semester': semester,
        'department': department,
      };

      await ref.read(campusNewsServiceProvider).createNewsPost(newsData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('News posted successfully!'), backgroundColor: Colors.green));
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: \$e'), backgroundColor: Colors.redAccent));
      }
    }
  }

  void _showImageDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0F2A1E),
        title: const Text('Add Cover Image URL', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: _imgUrlController,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Paste image URL (Drive/Web)',
            hintStyle: const TextStyle(color: Colors.white38),
            filled: true, fillColor: Colors.white10,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white38))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.neonCyan),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {});
            },
            child: const Text('Save', style: TextStyle(color: Colors.black)),
          ),
        ],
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
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    physics: const BouncingScrollPhysics(),
                    child: GlassContainer(
                      padding: const EdgeInsets.all(24),
                      borderRadius: BorderRadius.circular(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('Article Title'),
                          _buildTextField(_titleController, 'e.g. Student Club Event'),
                          const SizedBox(height: 24),
                          
                          _buildLabel('Content'),
                          _buildTextField(_contentController, 'Write your article here...', maxLines: 10),
                          const SizedBox(height: 24),

                          if (_imgUrlController.text.isNotEmpty)
                            Container(
                              height: 120,
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 24),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                image: DecorationImage(image: NetworkImage(ImageUtils.formatImageUrl(_imgUrlController.text)), fit: BoxFit.cover),
                              ),
                              child: Align(
                                alignment: Alignment.topRight,
                                child: IconButton(
                                  icon: const Icon(Icons.close, color: Colors.white),
                                  onPressed: () => setState(() => _imgUrlController.clear()),
                                ),
                              ),
                            )
                          else
                            SpringButton(
                              onTap: _showImageDialog,
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(vertical: 20),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.05),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.white.withOpacity(0.1), style: BorderStyle.solid), 
                                ),
                                child: const Column(
                                  children: [
                                    Icon(Icons.add_photo_alternate, color: Colors.white54, size: 32),
                                    SizedBox(height: 8),
                                    Text('Add Cover Image URL', style: TextStyle(color: Colors.white54)),
                                  ],
                                ),
                              ),
                            ),
                          const SizedBox(height: 32),

                          SpringButton(
                            onTap: _isSaving ? null : _submitNews,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              decoration: BoxDecoration(
                                color: AppTheme.neonPink,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [BoxShadow(color: AppTheme.neonPink.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 4))],
                              ),
                              child: Center(
                                child: _isSaving
                                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                  : const Text('Submit Article', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ),
                        ],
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
          SpringButton(onTap: () => Navigator.pop(context), child: const Icon(Icons.arrow_back, color: Colors.white)),
          const SizedBox(width: 16),
          Text('SUBMIT NEWS', style: AppTheme.titleLarge),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: const TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint, {int maxLines = 1}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: TextField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        maxLines: maxLines,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
          border: InputBorder.none,
        ),
      ),
    );
  }
}
