import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:appwrite/appwrite.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import '../classes/student_list_page.dart';
import '../classes/syllabus_editor_page.dart';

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
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.subjectsCollection,
            documentId: subId,
          );
          subName = subDoc.data['name'] ?? 'Unknown';
          subCode = subDoc.data['code'] ?? 'N/A';
        } catch (_) {}

        String className = 'Unknown Class';
        try {
          final classDoc = await databases.getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.classesCollection,
            documentId: classId,
          );
          className = classDoc.data['name'] ?? 'Unknown Class';
        } catch (_) {}

        int studentCount = 0;
        try {
          final studentsRes = await databases.listDocuments(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.profilesCollection,
            queries: [
              Query.equal('class_id', classId),
              Query.equal('role', 'student'),
              Query.equal('is_active', true),
              Query.limit(300),
            ],
          );
          studentCount = studentsRes.total;
        } catch (_) {}

        temp.add({
          'id': doc.$id,
          'subjectId': subId,
          'classId': classId,
          'name': subName,
          'code': subCode,
          'className': className,
          'students': studentCount,
          'progress': 0.0,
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
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                // ── Dashboard-style header ──────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 24, 16),
                  child: Row(
                    children: [
                      SpringButton(
                        onTap: () => Navigator.maybePop(context),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.teacherSecondary.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.library_books, color: AppTheme.teacherSecondary, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CURRICULUM',
                            style: AppTheme.labelSmall.copyWith(color: AppTheme.teacherSecondary, letterSpacing: 2),
                          ),
                          Text(
                            'MANAGE SUBJECTS',
                            style: AppTheme.titleLarge.copyWith(fontSize: 18),
                          ),
                        ],
                      ),
                      const Spacer(),
                      SpringButton(
                        onTap: () {
                          final user = userAsync.value;
                          if (user != null) {
                            setState(() => _isLoading = true);
                            _loadSubjects(user.$id);
                          }
                        },
                        child: const Icon(Icons.refresh, color: Colors.white54),
                      ),
                    ],
                  ),
                ),

                // ── Content ─────────────────────────────────────────────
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
                        return const Center(child: CircularProgressIndicator(color: AppTheme.teacherSecondary));
                      }

                      if (_subjects.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppTheme.teacherSecondary.withOpacity(0.1),
                                ),
                                child: const Icon(Icons.library_books_outlined, size: 64, color: AppTheme.teacherSecondary),
                              ),
                              const SizedBox(height: 16),
                              Text('No Subjects Assigned', style: AppTheme.titleLarge),
                              const SizedBox(height: 8),
                              const Text('Ask admin to assign subjects to you.', style: TextStyle(color: Colors.white54)),
                            ],
                          ),
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        physics: const BouncingScrollPhysics(),
                        itemCount: _subjects.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 16),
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
                                    Expanded(
                                      child: Text(
                                        '${subject['code']} • ${subject['className']}',
                                        style: AppTheme.labelSmall.copyWith(color: AppTheme.teacherSecondary),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppTheme.teacherPrimary.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        '${subject['students']} Students',
                                        style: const TextStyle(color: AppTheme.teacherPrimary, fontSize: 11, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(subject['name'], style: AppTheme.titleLarge.copyWith(fontSize: 22)),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    const Text('Syllabus Completion', style: TextStyle(color: Colors.white54, fontSize: 12)),
                                    const Spacer(),
                                    Text(
                                      '${(subject['progress'] * 100).toInt()}%',
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: LinearProgressIndicator(
                                    value: subject['progress'],
                                    minHeight: 8,
                                    backgroundColor: Colors.white10,
                                    color: AppTheme.teacherSecondary,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    TextButton.icon(
                                      icon: const Icon(Icons.edit_outlined, size: 16, color: AppTheme.teacherSecondary),
                                      label: const Text('Edit Syllabus', style: TextStyle(color: AppTheme.teacherSecondary)),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => SyllabusEditorPage(
                                              classSubjectId: subject['id'],
                                              subjectId: subject['subjectId'] ?? subject['id'],
                                              subjectName: subject['name'],
                                              teacherId: '',
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(width: 8),
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppTheme.teacherPrimary.withOpacity(0.3),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                      icon: const Icon(Icons.people_outline, size: 16, color: Colors.white),
                                      label: const Text('Students', style: TextStyle(color: Colors.white)),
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
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
