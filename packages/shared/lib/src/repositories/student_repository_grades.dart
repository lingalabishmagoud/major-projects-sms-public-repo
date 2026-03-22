import 'package:appwrite/appwrite.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:shared/src/models/grade_entry.dart';

extension StudentRepositoryGrades on StudentRepository {
  Future<List<GradeEntry>> getGrades(String userId) async {
    try {
      // Find the student record
      String studentId = userId; // Default fallback to auth ID like the teacher app does!
      final studentResp = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.studentsCollection,
        queries: [Query.equal('profile_id', userId), Query.limit(1)],
      );

      if (studentResp.documents.isNotEmpty) {
        studentId = studentResp.documents.first.$id;
      }
      
      // We will actually search for BOTH the resolved doc ID and the raw profile ID 
      // because seeded mock students don't have separate student docs and use raw profile IDs!
      final List<String> searchIds = [userId];
      if (studentId != userId) searchIds.add(studentId);

      // Fetch grades without complex queries that require custom indexes
      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradesCollection,
        queries: [
          Query.equal('student_id', searchIds),
          Query.limit(500),
        ],
      );

      if (response.documents.isEmpty) {
        return [];
      }
      final publishedDocs = response.documents.where((d) => 
          d.data['status'] == 'published' || d.data['status'] == 'verified'
      ).toList();
      if (publishedDocs.isEmpty) {
        return [];
      }
      publishedDocs.sort((a, b) => b.$createdAt.compareTo(a.$createdAt));

      final List<GradeEntry> entries = [];
      for (final doc in publishedDocs) {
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
          credits: int.tryParse(data['credits']?.toString() ?? '') ?? 3,
          feedback: data['feedback']?.toString() ?? '',
          componentsJson: data['components_json']?.toString(),
        ));
      }
      return entries;
    } catch (e) {
      throw 'Failed to fetch grades: $e';
    }
  }
}
