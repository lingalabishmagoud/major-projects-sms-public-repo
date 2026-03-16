import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:appwrite/appwrite.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:shared/src/services/auth_service.dart';

class SubjectsPage extends ConsumerStatefulWidget {
  const SubjectsPage({super.key});

  @override
  ConsumerState<SubjectsPage> createState() => _SubjectsPageState();
}

class _SubjectsPageState extends ConsumerState<SubjectsPage> {
  bool _isLoading = true;
  List<Map<String, String>> _subjects = [];
  bool _hasFetched = false;

  Future<void> _loadSubjects(String userId) async {
    try {
      final databases = Databases(Client()
          .setEndpoint(AppwriteConstants.endpoint)
          .setProject(AppwriteConstants.projectId));

      // Fetch user profile to get class_id
      final profileDoc = await databases.getDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        documentId: userId
      );
      
      final classId = profileDoc.data['class_id'];
      
      if (classId == null || classId.toString().isEmpty) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final classSubjectsRes = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classSubjectsCollection,
        queries: [Query.equal('class_id', classId), Query.limit(100)],
      );

      List<Map<String, String>> temp = [];
      for (var doc in classSubjectsRes.documents) {
        final subId = doc.data['subject_id'];
        final teacherId = doc.data['teacher_id'];
        
        String subName = 'Unknown';
        String subCode = 'N/A';
        try {
          final subDoc = await databases.getDocument(
            databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.subjectsCollection, documentId: subId
          );
          subName = subDoc.data['name'] ?? 'Unknown';
          subCode = subDoc.data['code'] ?? 'N/A';
        } catch (_) {}

        String facultyName = 'Unassigned';
        if (teacherId != null && teacherId != '') {
          try {
            final teacherDoc = await databases.getDocument(
              databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.profilesCollection, documentId: teacherId
            );
            facultyName = teacherDoc.data['full_name'] ?? 'Unassigned';
          } catch (_) {}
        }
        
        temp.add({
          'name': subName,
          'code': subCode,
          'faculty': facultyName,
        });
      }
      
      if (mounted) {
        setState(() {
          _subjects = temp;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProvider);

    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      SpringButton(onTap: () => Navigator.pop(context), child: const Icon(Icons.arrow_back, color: Colors.white)),
                      const SizedBox(width: 16),
                      Text('MY SUBJECTS', style: AppTheme.titleLarge),
                    ],
                  ),
                ),
                Expanded(
                  child: userAsync.when(
                    data: (user) {
                      if (user == null) {
                        return const Center(child: Text('Not authenticated.', style: TextStyle(color: Colors.white70)));
                      }
                      if (!_hasFetched) {
                        _hasFetched = true;
                        _loadSubjects(user.$id);
                      }

                      if (_isLoading) {
                        return const Center(child: CircularProgressIndicator(color: AppTheme.neonCyan));
                      }

                      if (_subjects.isEmpty) {
                        return const Center(child: Text('No subjects found for your class.', style: TextStyle(color: Colors.white70)));
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.all(20),
                        itemCount: _subjects.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 16),
                        itemBuilder: (context, index) {
                          final sub = _subjects[index];
                          return GlassContainer(
                            padding: const EdgeInsets.all(20),
                            borderRadius: BorderRadius.circular(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(sub['code']!, style: const TextStyle(color: AppTheme.neonCyan, fontWeight: FontWeight.bold)),
                                    const Icon(Icons.book, color: Colors.white24),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(sub['name']!, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 8),
                                Text('Faculty: ${sub['faculty']}', style: const TextStyle(color: Colors.white70)),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    _buildOption(Icons.call, 'Call'),
                                    const SizedBox(width: 12),
                                    _buildOption(Icons.chat, 'Chat'),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                    loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.neonCyan)),
                    error: (e, st) => Center(child: Text('Error: $e', style: const TextStyle(color: Colors.redAccent))),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOption(IconData icon, String label) {
    return Expanded(
      child: SpringButton(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white10,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: Colors.white70),
              const SizedBox(width: 8),
              Text(label, style: const TextStyle(color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }
}
