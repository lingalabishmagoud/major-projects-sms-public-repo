import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:appwrite/appwrite.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:shared/src/services/auth_service.dart';
import '../classes/student_list_page.dart';

class ManageSubjectsPage extends ConsumerStatefulWidget {
  const ManageSubjectsPage({super.key});

  @override
  ConsumerState<ManageSubjectsPage> createState() => _ManageSubjectsPageState();
}

class _ManageSubjectsPageState extends ConsumerState<ManageSubjectsPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _subjects = [];
  bool _hasFetched = false;

  Future<void> _loadSubjects(String teacherId) async {
    try {
      final databases = Databases(Client()
          .setEndpoint(AppwriteConstants.endpoint)
          .setProject(AppwriteConstants.projectId));

      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classSubjectsCollection,
        queries: [Query.equal('teacher_id', teacherId), Query.limit(100)],
      );

      List<Map<String, dynamic>> temp = [];
      for (var doc in response.documents) {
        final subId = doc.data['subject_id'];
        final classId = doc.data['class_id'];
        
        String subName = 'Unknown';
        String subCode = 'N/A';
        try {
          final subDoc = await databases.getDocument(
            databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.subjectsCollection, documentId: subId
          );
          subName = subDoc.data['name'] ?? 'Unknown';
          subCode = subDoc.data['code'] ?? 'N/A';
        } catch (_) {}

        String className = 'Unknown Class';
        try {
          final classDoc = await databases.getDocument(
            databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.classesCollection, documentId: classId
          );
          className = classDoc.data['name'] ?? 'Unknown Class';
        } catch (_) {}
        
        // Count students
        int studentCount = 0;
        try {
          final studentsRes = await databases.listDocuments(
            databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.profilesCollection,
            queries: [Query.equal('class_id', classId), Query.equal('role', 'student')]
          );
          studentCount = studentsRes.total;
        } catch(_) {}

        temp.add({
          'id': doc.$id,
          'subjectId': subId,
          'classId': classId,
          'name': subName,
          'code': subCode,
          'className': className,
          'students': studentCount,
          'progress': 0.0, // Replace with dynamic progress when implemented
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
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Manage Subjects'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline, color: AppTheme.teacherSecondary),
            onPressed: () {},
          )
        ],
      ),
      body: userAsync.when(
        data: (user) {
          if (user == null) {
            return const Center(child: Text('Not authenticated.', style: TextStyle(color: Colors.white70)));
          }
          if (!_hasFetched) {
            _hasFetched = true;
            _loadSubjects(user.$id); // Assuming teacher_id logic matches profile matching
          }

          if (_isLoading) {
            return const Center(child: CircularProgressIndicator(color: AppTheme.teacherSecondary));
          }

          if (_subjects.isEmpty) {
            return const Center(child: Text('No subjects assigned to you.', style: TextStyle(color: Colors.white70)));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(20),
            physics: const BouncingScrollPhysics(),
            itemCount: _subjects.length,
            separatorBuilder: (c, i) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final subject = _subjects[index];
              return GlassContainer(
                padding: const EdgeInsets.all(20),
                borderRadius: BorderRadius.circular(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${subject['code']} - ${subject['className']}', style: AppTheme.labelSmall.copyWith(color: AppTheme.teacherSecondary)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(12)),
                          child: Text('${subject['students']} Enrolled', style: const TextStyle(color: Colors.white70, fontSize: 10)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(subject['name'], style: AppTheme.titleLarge.copyWith(fontSize: 22)),
                    const SizedBox(height: 20),
                    const Text('Syllabus Completion', style: TextStyle(color: Colors.white54, fontSize: 12)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: subject['progress'],
                              minHeight: 8,
                              backgroundColor: Colors.white10,
                              color: AppTheme.teacherSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text('${(subject['progress'] * 100).toInt()}%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () {},
                          child: const Text('Edit Syllabus', style: TextStyle(color: AppTheme.textGrey)),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.teacherPrimary.withOpacity(0.3),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => StudentListPage(
                                  subject: AssignedSubject(
                                    id: subject['classId'],
                                    subjectId: subject['subjectId'],
                                    name: subject['name'],
                                    code: subject['code'],
                                    className: subject['className'],
                                    classId: subject['classId'],
                                  ),
                                ),
                              ),
                            );
                          },
                          child: const Text('Students & Attendance', style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.teacherSecondary)),
        error: (e, st) => Center(child: Text('Error: $e', style: const TextStyle(color: Colors.redAccent))),
      ),
    );
  }
}
