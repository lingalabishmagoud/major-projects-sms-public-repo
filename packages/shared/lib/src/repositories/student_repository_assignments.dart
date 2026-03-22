import 'package:appwrite/appwrite.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:shared/src/repositories/student_repository.dart';

extension StudentRepositoryAssignments on StudentRepository {
  Future<List<Map<String, dynamic>>> getAssignmentsForStudent(String userId) async {
    try {
      final studentResp = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.equal('\$id', userId), Query.limit(1)],
      );

      if (studentResp.documents.isEmpty) return [];

      final classId = studentResp.documents.first.data['class_id'] ?? '';
      if (classId.isEmpty) return [];

      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.assignmentsCollection,
        queries: [
          Query.equal('class_id', classId),
          Query.orderDesc('created_at'),
          Query.limit(100),
        ],
      );

      if (response.documents.isEmpty) return [];

      final docs = response.documents;

      // Gather unique IDs to fetch in parallel
      final subjectIds = docs
          .map((d) => d.data['subject_id'] as String? ?? '')
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList();
      final teacherIds = docs
          .map((d) => d.data['teacher_id'] as String? ?? '')
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList();

      // Parallel subject fetches
      final subjectFutures = subjectIds.map((sid) => databases
          .getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.subjectsCollection,
            documentId: sid,
          )
          .catchError((_) => null));

      // Try fetching teacher name directly from profiles collection using the stored teacher_id
      final teacherProfileFutures = teacherIds.map((tid) => databases
          .getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.profilesCollection,
            documentId: tid,
          )
          .catchError((_) => null));

      final parallelResults = await Future.wait([
        Future.wait(subjectFutures),
        Future.wait(teacherProfileFutures),
      ]);

      final subjectResults = parallelResults[0];
      final teacherProfileResults = parallelResults[1];

      // Build subject name map
      final Map<String, String> subjectMap = {};
      for (int i = 0; i < subjectIds.length; i++) {
        if (subjectResults[i] != null) {
          subjectMap[subjectIds[i]] =
              subjectResults[i]!.data['name'] ?? 'Unknown Subject';
        }
      }

      // Build teacher name map (profile direct lookup)
      final Map<String, String> teacherMap = {};
      for (int i = 0; i < teacherIds.length; i++) {
        if (teacherProfileResults[i] != null) {
          teacherMap[teacherIds[i]] =
              teacherProfileResults[i]!.data['full_name'] ?? 'Unknown Teacher';
        }
      }

      return docs.map((doc) {
        final data = doc.data;
        final sid = data['subject_id'] as String? ?? '';
        final tid = data['teacher_id'] as String? ?? '';
        return {
          'id': doc.$id,
          'title': data['title'],
          'description': data['description'] ?? '',
          'due_date': data['due_date'],
          'created_at': data['created_at'],
          'max_score': data['max_score'] ?? 100,
          'subject_name': subjectMap[sid] ?? 'Unknown Subject',
          'teacher_name': teacherMap[tid] ?? 'Unknown Teacher',
        };
      }).toList();
    } catch (e) {
      return [];
    }
  }
}
