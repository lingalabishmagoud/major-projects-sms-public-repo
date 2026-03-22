import 'package:appwrite/appwrite.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:shared/src/repositories/teacher_repository.dart';

extension TeacherRepositoryAssignments on TeacherRepository {
  Future<void> createAssignment({
    required String title,
    required String description,
    required String classId,
    required String subjectId,
    required String teacherId,
    required DateTime dueDate,
    required int maxScore,
  }) async {
    try {
      if (title.isEmpty || classId.isEmpty || subjectId.isEmpty) {
        throw 'Missing required fields';
      }

      await databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.assignmentsCollection,
        documentId: ID.unique(),
        data: {
          'title': title,
          'description': description,
          'class_id': classId,
          'subject_id': subjectId,
          'teacher_id': teacherId,
          'due_date': dueDate.toIso8601String(),
          'created_at': DateTime.now().toIso8601String(),
          'max_score': maxScore,
        },
      );
    } catch (e) {
      throw 'Failed to create assignment: $e';
    }
  }

  Future<List<Map<String, dynamic>>> getAssignmentsForTeacher(String teacherId) async {
    try {
      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.assignmentsCollection,
        queries: [
          Query.equal('teacher_id', teacherId),
          Query.orderDesc('created_at'),
          Query.limit(100),
        ],
      );

      if (response.documents.isEmpty) return [];

      // Collect unique subject & class IDs so we can fetch them in parallel
      final docs = response.documents;
      final subjectIds = docs.map((d) => d.data['subject_id'] as String? ?? '').where((id) => id.isNotEmpty).toSet().toList();
      final classIds   = docs.map((d) => d.data['class_id']   as String? ?? '').where((id) => id.isNotEmpty).toSet().toList();

      // Fetch all subjects + classes in parallel
      final subjectFutures = subjectIds.map((sid) => databases.getDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.subjectsCollection,
        documentId: sid,
      ).catchError((_) => null));

      final classFutures = classIds.map((cid) => databases.getDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classesCollection,
        documentId: cid,
      ).catchError((_) => null));

      final subjectResults = await Future.wait(subjectFutures);
      final classResults   = await Future.wait(classFutures);

      // Build lookup maps
      final Map<String, String> subjectMap = {};
      for (int i = 0; i < subjectIds.length; i++) {
        if (subjectResults[i] != null) {
          subjectMap[subjectIds[i]] = subjectResults[i]!.data['name'] ?? 'Unknown Subject';
        }
      }
      final Map<String, String> classMap = {};
      for (int i = 0; i < classIds.length; i++) {
        if (classResults[i] != null) {
          classMap[classIds[i]] = classResults[i]!.data['name'] ?? 'Unknown Class';
        }
      }

      return docs.map((doc) {
        final data = doc.data;
        return {
          'id': doc.$id,
          'title': data['title'],
          'description': data['description'] ?? '',
          'due_date': data['due_date'],
          'created_at': data['created_at'],
          'max_score': data['max_score'] ?? 100,
          'subject_name': subjectMap[data['subject_id'] ?? ''] ?? 'Unknown Subject',
          'class_name':   classMap[data['class_id']   ?? ''] ?? 'Unknown Class',
          'class_id': data['class_id'],
          'subject_id': data['subject_id'],
        };
      }).toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> deleteAssignment(String assignmentId) async {
    try {
      await databases.deleteDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.assignmentsCollection,
        documentId: assignmentId,
      );
    } catch (e) {
      throw 'Failed to delete assignment: $e';
    }
  }
}
