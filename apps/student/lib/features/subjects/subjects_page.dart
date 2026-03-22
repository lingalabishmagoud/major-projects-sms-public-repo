import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:appwrite/appwrite.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:shared/src/services/auth_service.dart';
import '../chat/chat_page.dart';
import 'syllabus_view_page.dart';

class SubjectsPage extends ConsumerStatefulWidget {
  const SubjectsPage({super.key});

  @override
  ConsumerState<SubjectsPage> createState() => _SubjectsPageState();
}

class _SubjectsPageState extends ConsumerState<SubjectsPage> {
  bool _isLoading = true;
  List<Map<String, String>> _subjects = [];
  bool _hasFetched = false;
  String? _myProfileId;
  String? _myName;

  Future<void> _loadSubjects(String userId) async {
    try {
      final databases = Databases(Client()
          .setEndpoint(AppwriteConstants.endpoint)
          .setProject(AppwriteConstants.projectId));

      // Fetch user profile to get class_id and myProfileId
      final profileRes = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.equal('user_id', userId), Query.limit(1)]
      );

      final profileDoc = profileRes.documents.isNotEmpty ? profileRes.documents.first : await databases.getDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        documentId: userId
      );
      
      _myProfileId = profileDoc.$id;
      _myName = profileDoc.data['full_name'] ?? 'Student';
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
        final teacherId = doc.data['teacher_id'];
        
        String subName = 'Unknown';
        String subCode = 'N/A';
        String subType = 'Theory';
        final rawSubId = doc.data['subject_id'] as String? ?? '';
        try {
          final subDoc = await databases.getDocument(
            databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.subjectsCollection, documentId: rawSubId
          );
          subName = subDoc.data['name'] ?? 'Unknown';
          subCode = subDoc.data['code'] ?? 'N/A';
          subType = subDoc.data['type'] ?? 'Theory';
        } catch (_) {}

        String facultyName = 'Unassigned';
        String actualTeacherId = '';
        if (teacherId != null && teacherId != '') {
          actualTeacherId = teacherId;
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
          'type': subType,
          'faculty': facultyName,
          'teacherId': actualTeacherId,
          'classSubjectId': doc.$id,
          'subjectId': rawSubId,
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

  Future<void> _startPrivateChatWithTeacher(String targetUserId, String targetName) async {
    if (_myProfileId == null || targetUserId.isEmpty) return;

    final client = Client().setEndpoint(AppwriteConstants.endpoint).setProject(AppwriteConstants.projectId);
    final db = Databases(client);

    try {
      // 1. Check if conversation already exists where Members match
      final myConvosResp = await db.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.conversationMembersCollection,
        queries: [Query.equal('user_id', _myProfileId!), Query.limit(100)],
      );
      
      String? existingConvId;
      for (var m in myConvosResp.documents) {
        final cId = m.data['conversation_id'];
        if (cId == null) continue;
        // checking the conversation
        try {
          final convo = await db.getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.conversationsCollection,
            documentId: cId,
          );
          if (convo.data['type'] == 'private') {
            final otherMember = await db.listDocuments(
              databaseId: AppwriteConstants.databaseId,
              collectionId: AppwriteConstants.conversationMembersCollection,
              queries: [Query.equal('conversation_id', cId), Query.equal('user_id', targetUserId), Query.limit(1)],
            );
            if (otherMember.documents.isNotEmpty) {
              existingConvId = cId;
              break;
            }
          }
        } catch (_) {}
      }

      if (existingConvId != null) {
        _navigateChat(existingConvId, targetName, targetUserId);
        return;
      }

      // 2. Create new private chat
      final convId = ID.unique();
      await db.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.conversationsCollection,
        documentId: convId,
        data: {'type': 'private', 'name': '$_myName & $targetName', 'created_by': _myProfileId!, 'last_message': '', 'class_id': ''},
      );
      await db.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.conversationMembersCollection,
        documentId: ID.unique(),
        data: {'conversation_id': convId, 'user_id': _myProfileId!, 'role': 'member', 'user_name': _myName ?? ''},
      );
      await db.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.conversationMembersCollection,
        documentId: ID.unique(),
        data: {'conversation_id': convId, 'user_id': targetUserId, 'role': 'member', 'user_name': targetName},
      );
      _navigateChat(convId, targetName, targetUserId);

    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error starting chat: $e')));
    }
  }

  void _navigateChat(String convId, String name, String otherProfileId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatDetailScreen(
          convId: convId,
          name: name,
          isGroup: false,
          myProfileId: _myProfileId ?? '',
          myName: _myName ?? 'Me',
          accentColor: AppTheme.neonCyan,
          otherProfileId: otherProfileId,
        ),
      ),
    );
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
                          final teacherId = sub['teacherId'] ?? '';
                          final isLab = (sub['type'] ?? '').toLowerCase() == 'lab';
                          final typeColor = isLab ? Colors.orangeAccent : AppTheme.neonCyan;
                          final typeIcon = isLab ? Icons.science : Icons.menu_book;

                          return GlassContainer(
                            padding: const EdgeInsets.all(20),
                            borderRadius: BorderRadius.circular(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: typeColor.withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(color: typeColor.withOpacity(0.35)),
                                      ),
                                      child: Icon(typeIcon, color: typeColor, size: 22),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(sub['name']!, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                                          const SizedBox(height: 6),
                                          Row(
                                            children: [
                                              // Type badge
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: typeColor.withOpacity(0.15),
                                                  borderRadius: BorderRadius.circular(6),
                                                  border: Border.all(color: typeColor.withOpacity(0.4)),
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Icon(typeIcon, color: typeColor, size: 10),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      isLab ? 'Lab' : 'Theory',
                                                      style: TextStyle(color: typeColor, fontSize: 10, fontWeight: FontWeight.bold),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              // Code badge
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: Colors.white.withOpacity(0.08),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: Text(sub['code']!, style: const TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.bold)),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text('Faculty: ${sub['faculty']}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    // View Syllabus
                                    Expanded(
                                      child: SpringButton(
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => SyllabusViewPage(
                                                classSubjectId: sub['classSubjectId'] ?? '',
                                                subjectName: sub['name'] ?? '',
                                                subjectCode: sub['code'] ?? '',
                                                subjectType: sub['type'] ?? 'Theory',
                                                facultyName: sub['faculty'] ?? '',
                                                accentColor: typeColor,
                                              ),
                                            ),
                                          );
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(vertical: 9),
                                          decoration: BoxDecoration(
                                            color: typeColor.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(10),
                                            border: Border.all(color: typeColor.withOpacity(0.3)),
                                          ),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(Icons.list_alt, size: 15, color: typeColor),
                                              const SizedBox(width: 6),
                                              Text('Syllabus', style: TextStyle(color: typeColor, fontSize: 13, fontWeight: FontWeight.w600)),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    // Chat
                                    Expanded(
                                      child: Opacity(
                                        opacity: teacherId.isNotEmpty ? 1.0 : 0.4,
                                        child: _buildOption(Icons.chat, 'Chat', teacherId.isNotEmpty ? () {
                                          _startPrivateChatWithTeacher(teacherId, sub['faculty']!);
                                        } : null),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    // Call
                                    Expanded(
                                      child: _buildOption(Icons.call, 'Call', () {
                                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Call feature coming soon 🚀'), backgroundColor: Colors.orange));
                                      }),
                                    ),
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

  Widget _buildOption(IconData icon, String label, VoidCallback? onTap) {
    return Expanded(
      child: SpringButton(
        onTap: onTap,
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
