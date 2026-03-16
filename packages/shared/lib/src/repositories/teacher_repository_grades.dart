import 'dart:convert';
import 'package:appwrite/appwrite.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:shared/src/models/grading_template.dart';
import 'package:shared/src/models/grade_entry.dart';
import 'package:shared/src/models/regulation.dart';

extension TeacherRepositoryGrades on TeacherRepository {
  Future<List<GradingTemplate>> getGradingTemplates() async {
    try {
      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradingTemplatesCollection,
        queries: [Query.orderDesc('created_at'), Query.limit(100)],
      );
      return response.documents
          .map((d) => GradingTemplate.fromJson(d.data))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Fetch the regulation document for a given template
  Future<Regulation?> getRegulationForTemplate(GradingTemplate template) async {
    if (template.regulationId == null) return null;
    try {
      final doc = await databases.getDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.regulationsCollection,
        documentId: template.regulationId!,
      );
      return Regulation.fromJson(doc.data);
    } catch (_) {
      return null;
    }
  }

  Future<void> submitGrades(List<GradeEntry> grades) async {
    final user = await account.get();
    final teacherId = user.$id;
    String teacherName = teacherId;
    try {
      final t = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.teachersCollection,
        queries: [Query.equal('profile_id', teacherId), Query.limit(1)],
      );
      if (t.documents.isNotEmpty) {
        teacherName = t.documents.first.data['full_name']?.toString() ?? teacherName;
      }
    } catch (_) {}

    for (final grade in grades) {
      if (grade.studentId == null) continue;
      await databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradesCollection,
        documentId: ID.unique(),
        data: {
          'student_id': grade.studentId,
          'template_id': grade.templateId,
          'teacher_id': teacherId,
          'subject_id': grade.subjectName,
          'score': grade.score,
          'max_score': grade.maxScore,
          'grade': grade.grade,
          'exam_type': grade.examType,
          'exam_type_key': grade.examTypeKey,
          'regulation': grade.regulation,
          'components_json': grade.componentsJson,
          'status': 'pending',
        },
      );
    }

    // After submission — create admin notification
    if (grades.isNotEmpty) {
      await _createSubmissionNotification(
        teacherName: teacherName,
        subjectId: grades.first.subjectName,
        templateId: grades.first.templateId ?? '',
        examType: grades.first.examType,
        regulation: grades.first.regulation ?? '',
        studentCount: grades.length,
      );
    }
  }

  Future<void> _createSubmissionNotification({
    required String teacherName,
    required String subjectId,
    required String templateId,
    required String examType,
    required String regulation,
    required int studentCount,
  }) async {
    try {
      // Resolve subject name
      String subjectName = subjectId;
      try {
        final sub = await databases.getDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.subjectsCollection,
          documentId: subjectId,
        );
        subjectName = sub.data['name']?.toString() ?? subjectName;
      } catch (_) {}

      await databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.adminNotificationsCollection,
        documentId: ID.unique(),
        data: {
          'title': '📋 Grade Submission: $subjectName',
          'message':
              '$teacherName submitted $examType grades for $subjectName ($studentCount students) [$regulation]. Ready for your review.',
          'type': 'grade_submission',
          'is_read': false,
          'data_json': jsonEncode({
            'template_id': templateId,
            'subject_id': subjectId,
            'teacher_name': teacherName,
          }),
        },
      );
    } catch (_) {
      // Notification failure is non-critical
    }
  }
}
