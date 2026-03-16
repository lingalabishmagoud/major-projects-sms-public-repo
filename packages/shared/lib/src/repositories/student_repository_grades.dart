import 'package:appwrite/appwrite.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:shared/src/models/grade_entry.dart';

extension StudentRepositoryGrades on StudentRepository {
  Future<List<GradeEntry>> getGrades(String userId) async {
    try {
      final databases = Databases(Client()
          .setEndpoint(AppwriteConstants.endpoint)
          .setProject(AppwriteConstants.projectId));

      // Find the student record
      final studentResp = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.studentsCollection,
        queries: [Query.equal('profile_id', userId), Query.limit(1)],
      );

      if (studentResp.documents.isEmpty) return [];

      final studentId = studentResp.documents.first.$id;

      // Fetch only published grades
      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradesCollection,
        queries: [
          Query.equal('student_id', studentId),
          Query.equal('status', 'published'),
          Query.orderDesc(r'$createdAt'),
          Query.limit(100),
        ],
      );

      final List<GradeEntry> entries = [];
      for (final doc in response.documents) {
        final data = doc.data;
        String subjectName = data['subject_id']?.toString() ?? 'Unknown Subject';

        // Try to fetch the actual subject name
        try {
          final subject = await databases.getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.subjectsCollection,
            documentId: data['subject_id'],
          );
          subjectName = subject.data['name']?.toString() ?? subjectName;
        } catch (_) {}

        entries.add(GradeEntry(
          id: doc.$id,
          studentId: studentId,
          templateId: data['template_id']?.toString(),
          status: data['status']?.toString(),
          regulation: data['regulation']?.toString(),
          subjectName: subjectName,
          grade: data['grade']?.toString() ?? 'F',
          score: double.tryParse(data['score'].toString()) ?? 0.0,
          maxScore: double.tryParse(data['max_score'].toString()) ?? 100.0,
          examType: data['exam_type']?.toString() ?? 'Exam',
          examTypeKey: data['exam_type_key']?.toString(),
          feedback: data['feedback']?.toString() ?? '',
          componentsJson: data['components_json']?.toString(),
        ));
      }
      return entries;
    } catch (e) {
      return [];
    }
  }
}
