import 'dart:convert';
import 'package:appwrite/appwrite.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:shared/src/models/grading_template.dart';
import 'package:shared/src/models/grade_entry.dart';
import 'package:shared/src/models/grade_submission.dart';
import 'package:shared/src/models/regulation.dart';

extension TeacherRepositoryGrades on TeacherRepository {
  Future<List<GradingTemplate>> getGradingTemplates() async {
    try {
      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradingTemplatesCollection,
        queries: [Query.orderDesc(r'$createdAt'), Query.limit(100)],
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

  /// Check if teacher already submitted for template+class+subject.
  /// Returns the GradeSubmission if it exists, null otherwise.
  Future<GradeSubmission?> getExistingSubmission({
    required String templateId,
    required String classId,
    required String subjectId,
    required String teacherId,
  }) async {
    try {
      final res = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradeSubmissionsCollection,
        queries: [
          Query.equal('template_id', templateId),
          Query.equal('class_id', classId),
          Query.equal('subject_id', subjectId),
          Query.equal('teacher_id', teacherId),
          Query.limit(1),
        ],
      );
      if (res.documents.isEmpty) return null;
      return GradeSubmission.fromJson(res.documents.first.data);
    } catch (_) {
      return null;
    }
  }

  /// Get the existing grades submitted previously
  Future<List<GradeEntry>> getSubmittedGrades({
    required String templateId,
    required String classId,
    required String subjectId,
  }) async {
    try {
      final res = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradesCollection,
        queries: [
          Query.equal('template_id', templateId),
          Query.equal('class_id', classId),
          Query.equal('subject_id', subjectId),
          Query.limit(200),
        ],
      );
      return res.documents.map((d) => GradeEntry.fromJson(d.data)).toList();
    } catch (_) {
      return [];
    }
  }

  /// Request admin to allow editing a verified submission
  Future<void> requestEdit(String submissionId) async {
    await databases.updateDocument(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.gradeSubmissionsCollection,
      documentId: submissionId,
      data: {'edit_requested': true},
    );
  }

  Future<void> submitGrades({
    required List<GradeEntry> grades,
    required String classId,
    required String className,
    required String subjectId,
    required String subjectName,
    required String templateId,
    required int? year,
    required int? semester,
    required String regulation,
    required String examTypeKey,
    String branch = '',
    bool isDraft = false,
  }) async {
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

    // Fetch credits once
    int credits = 3;
    try {
      final sub = await databases.getDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.subjectsCollection,
        documentId: subjectId,
      );
      credits = sub.data['credits'] ?? 3;
    } catch (_) {}

    // Check for an existing submission to update vs create
    final existing = await getExistingSubmission(
      templateId: templateId,
      classId: classId,
      subjectId: subjectId,
      teacherId: teacherId,
    );

    if (existing != null) {
      // Delete old grade documents for resubmission
      try {
        final oldGrades = await databases.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.gradesCollection,
          queries: [
            Query.equal('template_id', templateId),
            Query.equal('class_id', classId),
            Query.equal('subject_id', subjectId),
            Query.limit(200),
          ],
        );
        for (final doc in oldGrades.documents) {
          await databases.deleteDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.gradesCollection,
            documentId: doc.$id,
          );
        }
      } catch (_) {}
    }

    // Submit grade documents
    for (final grade in grades) {
      await databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradesCollection,
        documentId: ID.unique(),
        data: {
          'student_id': grade.studentId,
          'template_id': templateId,
          'teacher_id': teacherId,
          'subject_id': subjectId,
          'class_id': classId,
          'score': grade.score,
          'max_score': grade.maxScore,
          'grade': grade.grade,
          'exam_type': grade.examType,
          'exam_type_key': examTypeKey,
          'regulation': regulation,
          'components_json': grade.componentsJson,
          'credits': credits,
          'status': isDraft ? 'draft' : 'pending',
          'is_absent': grade.isAbsent,
        },
      );
    }

    final studentCount = grades.length;

    // Create or update submission tracker
    if (existing != null) {
      await databases.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradeSubmissionsCollection,
        documentId: existing.id,
        data: {
          'status': isDraft ? 'draft' : 'pending',
          'edit_requested': false,
          'student_count': studentCount,
        },
      );
    } else {
      await databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradeSubmissionsCollection,
        documentId: ID.unique(),
        data: {
          'template_id': templateId,
          'class_id': classId,
          'subject_id': subjectId,
          'teacher_id': teacherId,
          'status': isDraft ? 'draft' : 'pending',
          'class_name': className,
          'subject_name': subjectName,
          'branch': branch,
          'year': year,
          'semester': semester,
          'regulation': regulation,
          'exam_type_key': examTypeKey,
          'student_count': studentCount,
          'edit_requested': false,
        },
      );
    }
 
    // Only notify admin if NOT a draft
    if (!isDraft) {
      await _createSubmissionNotification(
        teacherName: teacherName,
        subjectName: subjectName,
        templateId: templateId,
        examType: examTypeKey,
        regulation: regulation,
        studentCount: studentCount,
        isResubmission: existing != null,
      );
    }
  }

  Future<void> _createSubmissionNotification({
    required String teacherName,
    required String subjectName,
    required String templateId,
    required String examType,
    required String regulation,
    required int studentCount,
    bool isResubmission = false,
  }) async {
    try {
      final prefix = isResubmission ? '🔄 Re-submission' : '📋 Grade Submission';
      await databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.adminNotificationsCollection,
        documentId: ID.unique(),
        data: {
          'title': '$prefix: $subjectName',
          'message':
              '$teacherName submitted $examType grades for $subjectName ($studentCount students) [$regulation]. Ready for your review.',
          'type': 'grade_submission',
          'is_read': false,
          'data_json': jsonEncode({
            'template_id': templateId,
            'subject_name': subjectName,
            'teacher_name': teacherName,
          }),
        },
      );
    } catch (_) {}
  }
}
