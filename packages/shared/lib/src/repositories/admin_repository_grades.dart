import 'dart:convert';
import 'package:appwrite/appwrite.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:shared/src/models/grading_template.dart';
import 'package:shared/src/models/grade_entry.dart';
import 'package:shared/src/models/regulation.dart';
import 'package:shared/src/models/admin_notification.dart';

extension AdminRepositoryGrades on AdminRepository {
  // ─────────────────── REGULATIONS ───────────────────

  Future<List<Regulation>> getRegulations() async {
    try {
      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.regulationsCollection,
        queries: [Query.orderDesc('created_at'), Query.limit(50)],
      );
      return response.documents
          .map((d) => Regulation.fromJson(d.data))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> createRegulation({
    required String name,
    required String description,
    required Map<String, dynamic> config, // examTypeKey → {totalMarks, components}
  }) async {
    final user = await account.get();
    await databases.createDocument(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.regulationsCollection,
      documentId: ID.unique(),
      data: {
        'name': name,
        'description': description,
        'config_json': jsonEncode(config),
        'created_by': user.$id,
        'created_at': DateTime.now().toIso8601String(),
      },
    );
  }

  Future<void> deleteRegulation(String regulationId) async {
    await databases.deleteDocument(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.regulationsCollection,
      documentId: regulationId,
    );
  }

  // ─────────────────── GRADING TEMPLATES ───────────────────

  Future<void> createGradingTemplate({
    required String name,
    required String description,
    required String regulation,
    required String examTypeKey,
    required String regulationId,
    required double maxMarks,
  }) async {
    final user = await account.get();
    await databases.createDocument(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.gradingTemplatesCollection,
      documentId: ID.unique(),
      data: {
        'name': name,
        'description': description,
        'max_marks': maxMarks,
        'regulation': regulation,
        'exam_type_key': examTypeKey,
        'regulation_id': regulationId,
        'created_by': user.$id,
        'created_at': DateTime.now().toIso8601String(),
      },
    );
  }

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

  // ─────────────────── PENDING GRADES ───────────────────

  Future<List<GradeEntry>> getPendingGrades() async {
    try {
      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradesCollection,
        queries: [
          Query.equal('status', 'pending'),
          Query.orderDesc(r'$createdAt'),
          Query.limit(200),
        ],
      );

      final List<GradeEntry> entries = [];
      for (final doc in response.documents) {
        final data = doc.data;
        String subjectName = data['subject_id']?.toString() ?? '—';
        try {
          final sub = await databases.getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.subjectsCollection,
            documentId: data['subject_id'],
          );
          subjectName = sub.data['name']?.toString() ?? subjectName;
        } catch (_) {}

        String studentName = data['student_id']?.toString() ?? '—';
        try {
          final stu = await databases.getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.studentsCollection,
            documentId: data['student_id'],
          );
          studentName = stu.data['full_name']?.toString() ?? studentName;
        } catch (_) {}

        entries.add(GradeEntry(
          id: doc.$id,
          studentId: data['student_id']?.toString(),
          studentName: studentName,
          templateId: data['template_id']?.toString(),
          status: data['status']?.toString(),
          regulation: data['regulation']?.toString(),
          subjectName: subjectName,
          grade: data['grade']?.toString() ?? 'F',
          score: double.tryParse(data['score'].toString()) ?? 0.0,
          maxScore: double.tryParse(data['max_score'].toString()) ?? 100.0,
          examType: data['exam_type']?.toString() ?? 'Exam',
          examTypeKey: data['exam_type_key']?.toString(),
          componentsJson: data['components_json']?.toString(),
        ));
      }
      return entries;
    } catch (_) {
      return [];
    }
  }

  /// Returns subject-level submission summary for the dashboard.
  /// Groups pending grades by template → subject, counting students per group.
  Future<List<SubjectSubmissionSummary>> getSubmissionDashboard() async {
    try {
      // Get all pending grade documents
      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradesCollection,
        queries: [
          Query.equal('status', 'pending'),
          Query.limit(500),
        ],
      );

      // Group: templateId → subjectId → {teacherId, students}
      final Map<String, Map<String, _SubjectGroup>> grouped = {};
      for (final doc in response.documents) {
        final data = doc.data;
        final templateId = data['template_id']?.toString() ?? '';
        final subjectId = data['subject_id']?.toString() ?? '';
        final teacherId = data['teacher_id']?.toString() ?? '';
        if (templateId.isEmpty || subjectId.isEmpty) continue;
        grouped.putIfAbsent(templateId, () => {});
        grouped[templateId]!.putIfAbsent(subjectId, () => _SubjectGroup(teacherId));
        grouped[templateId]![subjectId]!.studentCount++;
      }

      final List<SubjectSubmissionSummary> result = [];

      for (final templateEntry in grouped.entries) {
        // Fetch template name
        String templateName = templateEntry.key;
        String examType = '';
        String regulation = '';
        try {
          final t = await databases.getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.gradingTemplatesCollection,
            documentId: templateEntry.key,
          );
          templateName = t.data['name']?.toString() ?? templateName;
          examType = t.data['exam_type_key']?.toString() ?? '';
          regulation = t.data['regulation']?.toString() ?? '';
        } catch (_) {}

        final List<SubjectEntry> subjects = [];
        for (final subjEntry in templateEntry.value.entries) {
          String subjectName = subjEntry.key;
          try {
            final s = await databases.getDocument(
              databaseId: AppwriteConstants.databaseId,
              collectionId: AppwriteConstants.subjectsCollection,
              documentId: subjEntry.key,
            );
            subjectName = s.data['name']?.toString() ?? subjectName;
          } catch (_) {}

          subjects.add(SubjectEntry(
            subjectId: subjEntry.key,
            subjectName: subjectName,
            teacherId: subjEntry.value.teacherId,
            studentCount: subjEntry.value.studentCount,
          ));
        }

        result.add(SubjectSubmissionSummary(
          templateId: templateEntry.key,
          templateName: templateName,
          examTypeKey: examType,
          regulation: regulation,
          submittedSubjects: subjects,
        ));
      }

      return result;
    } catch (_) {
      return [];
    }
  }

  Future<void> publishGrades(List<String> gradeIds) async {
    for (final id in gradeIds) {
      await databases.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradesCollection,
        documentId: id,
        data: {'status': 'published'},
      );
    }
  }

  // ─────────────────── NOTIFICATIONS ───────────────────

  Future<List<AdminNotification>> getUnreadNotifications() async {
    try {
      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.adminNotificationsCollection,
        queries: [
          Query.equal('is_read', false),
          Query.orderDesc(r'$createdAt'),
          Query.limit(50),
        ],
      );
      return response.documents
          .map((d) => AdminNotification.fromJson(d.data))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> markNotificationRead(String notificationId) async {
    await databases.updateDocument(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.adminNotificationsCollection,
      documentId: notificationId,
      data: {'is_read': true},
    );
  }

  Future<void> markAllNotificationsRead() async {
    final unread = await getUnreadNotifications();
    for (final n in unread) {
      await markNotificationRead(n.id);
    }
  }
}

// Internal helper
class _SubjectGroup {
  final String teacherId;
  int studentCount = 0;
  _SubjectGroup(this.teacherId);
}

/// Summary of submissions grouped by template
class SubjectSubmissionSummary {
  final String templateId;
  final String templateName;
  final String examTypeKey;
  final String regulation;
  final List<SubjectEntry> submittedSubjects;

  SubjectSubmissionSummary({
    required this.templateId,
    required this.templateName,
    required this.examTypeKey,
    required this.regulation,
    required this.submittedSubjects,
  });
}

class SubjectEntry {
  final String subjectId;
  final String subjectName;
  final String teacherId;
  final int studentCount;

  SubjectEntry({
    required this.subjectId,
    required this.subjectName,
    required this.teacherId,
    required this.studentCount,
  });
}
