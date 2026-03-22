import 'dart:convert';
import 'package:appwrite/appwrite.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:shared/src/models/grading_template.dart';
import 'package:shared/src/models/grade_entry.dart';
import 'package:shared/src/models/grade_submission.dart';
import 'package:shared/src/models/regulation.dart';
import 'package:shared/src/models/admin_notification.dart';

extension AdminRepositoryGrades on AdminRepository {
  // ─────────────────── REGULATIONS ───────────────────

  Future<List<Regulation>> getRegulations() async {
    try {
      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.regulationsCollection,
        queries: [Query.orderDesc(r'$createdAt'), Query.limit(50)],
      );
      return response.documents
          .map((d) => Regulation.fromJson({r'$id': d.$id, ...d.data}))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> createRegulation({
    required String name,
    required String description,
    required Map<String, dynamic> config,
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

  Future<void> updateRegulation({
    required String regulationId,
    required String name,
    required String description,
    required Map<String, dynamic> config,
  }) async {
    await databases.updateDocument(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.regulationsCollection,
      documentId: regulationId,
      data: {
        'name': name,
        'description': description,
        'config_json': jsonEncode(config),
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
    required int year,
    required int semester,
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
        'year': year,
        'semester': semester,
        'created_by': user.$id,
        'created_at': DateTime.now().toIso8601String(),
      },
    );
  }

  Future<void> updateGradingTemplate({
    required String templateId,
    required String name,
    required String description,
    required String regulation,
    required String examTypeKey,
    required String regulationId,
    required double maxMarks,
    required int year,
    required int semester,
  }) async {
    await databases.updateDocument(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.gradingTemplatesCollection,
      documentId: templateId,
      data: {
        'name': name,
        'description': description,
        'max_marks': maxMarks,
        'regulation': regulation,
        'exam_type_key': examTypeKey,
        'regulation_id': regulationId,
        'year': year,
        'semester': semester,
      },
    );
  }

  Future<void> deleteGradingTemplate(String templateId) async {
    await databases.deleteDocument(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.gradingTemplatesCollection,
      documentId: templateId,
    );
  }

  Future<List<GradingTemplate>> getGradingTemplates() async {
    try {
      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradingTemplatesCollection,
        queries: [Query.orderDesc(r'$createdAt'), Query.limit(100)],
      );
      return response.documents
          .map((d) => GradingTemplate.fromJson({r'$id': d.$id, ...d.data}))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ─────────────────── GRADE SUBMISSIONS (new hierarchy) ───────────────────

  /// Fetch all grade submissions (teacher submissions), optionally filtered
  Future<List<GradeSubmission>> getGradeSubmissions({String? templateId}) async {
    try {
      final queries = <String>[
        Query.orderDesc(r'$createdAt'),
        Query.limit(500),
      ];
      if (templateId != null) {
        queries.add(Query.equal('template_id', templateId));
      }
      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradeSubmissionsCollection,
        queries: queries,
      );
      return response.documents
          .map((d) => GradeSubmission.fromJson({r'$id': d.$id, ...d.data}))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Gets a map of Template ID -> (Map of Class ID -> Number of Expected Subjects)
  Future<Map<String, Map<String, int>>> getTemplateExpectations(List<GradingTemplate> templates) async {
    final Map<String, Map<String, int>> expectations = {};
    try {
      // Prefetch subjects to check their type
      final subjResp = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.subjectsCollection,
        queries: [Query.limit(500)],
      );
      final subjTypeMap = <String, String>{};
      for (final doc in subjResp.documents) {
        subjTypeMap[doc.$id] = doc.data['type'] ?? 'Theory';
      }

      for (final t in templates) {
        final queries = <String>[Query.limit(100)];
        if (t.year != null) queries.add(Query.equal('year', t.year));
        if (t.semester != null) queries.add(Query.equal('semester', t.semester));

        final classResp = await databases.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.classesCollection,
          queries: queries.isEmpty ? [Query.limit(100)] : queries,
        );

        final Map<String, int> classMap = {};
        for (final doc in classResp.documents) {
          final subResp = await databases.listDocuments(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.classSubjectsCollection,
            queries: [
              Query.equal('class_id', doc.$id),
              Query.limit(50),
            ],
          );
          
          int expectedCount = 0;
          for (final classSubj in subResp.documents) {
            final sId = classSubj.data['subject_id'];
            final sType = subjTypeMap[sId] ?? 'Theory';
            
            // Apply JNTU rules for expectation counting
            if (t.examTypeKey == 'mid' && sType != 'Theory') continue;
            if ((t.examTypeKey == 'internal_lab' || t.examTypeKey == 'external_lab') && sType != 'Lab') continue;
            
            expectedCount++;
          }
          classMap[doc.$id] = expectedCount;
        }
        expectations[t.id] = classMap;
      }
    } catch (_) {}
    return expectations;
  }

  /// Verify a class-level submission: mark all pending submissions for
  /// (templateId, classId) as 'verified'
  Future<void> verifyClassSubmissions({
    required String templateId,
    required String classId,
  }) async {
    try {
      final res = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradeSubmissionsCollection,
        queries: [
          Query.equal('template_id', templateId),
          Query.equal('class_id', classId),
          Query.equal('status', 'pending'),
          Query.limit(100),
        ],
      );
      for (final doc in res.documents) {
        await databases.updateDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.gradeSubmissionsCollection,
          documentId: doc.$id,
          data: {'status': 'verified', 'edit_requested': false},
        );
      }
      // Also mark actual grade docs as verified
      final gradeRes = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradesCollection,
        queries: [
          Query.equal('template_id', templateId),
          Query.equal('class_id', classId),
          Query.equal('status', 'pending'),
          Query.limit(500),
        ],
      );
      for (final doc in gradeRes.documents) {
        await databases.updateDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.gradesCollection,
          documentId: doc.$id,
          data: {'status': 'verified'},
        );
      }
    } catch (_) {}
  }

  /// Allow a teacher to edit: mark submission (and grades) back to pending
  Future<void> allowEditForSubmission(String submissionId) async {
    await databases.updateDocument(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.gradeSubmissionsCollection,
      documentId: submissionId,
      data: {'status': 'pending', 'edit_requested': true},
    );
  }

  /// Publish all verified grades for a template
  Future<void> publishTemplateGrades(String templateId) async {
    // Update all verified grade_submissions for this template → published
    try {
      final subRes = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradeSubmissionsCollection,
        queries: [
          Query.equal('template_id', templateId),
          Query.limit(500),
        ],
      );
      for (final doc in subRes.documents) {
        if (doc.data['status'] == 'verified') {
          await databases.updateDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.gradeSubmissionsCollection,
            documentId: doc.$id,
            data: {'status': 'published'},
          );
        }
      }
      // Update actual grade records
      final gradeRes = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradesCollection,
        queries: [
          Query.equal('template_id', templateId),
          Query.limit(500),
        ],
      );
      for (final doc in gradeRes.documents) {
        if (doc.data['status'] == 'verified') {
          await databases.updateDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.gradesCollection,
            documentId: doc.$id,
            data: {'status': 'published'},
          );
        }
      }
    } catch (_) {}
  }

  /// Unpublish all published grades for a template
  Future<void> unpublishTemplateGrades(String templateId) async {
    try {
      final subRes = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradeSubmissionsCollection,
        queries: [
          Query.equal('template_id', templateId),
          Query.limit(500),
        ],
      );
      for (final doc in subRes.documents) {
        if (doc.data['status'] == 'published') {
          await databases.updateDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.gradeSubmissionsCollection,
            documentId: doc.$id,
            data: {'status': 'verified'},
          );
        }
      }
      final gradeRes = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradesCollection,
        queries: [
          Query.equal('template_id', templateId),
          Query.limit(500),
        ],
      );
      for (final doc in gradeRes.documents) {
        if (doc.data['status'] == 'published') {
          await databases.updateDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.gradesCollection,
            documentId: doc.$id,
            data: {'status': 'verified'},
          );
        }
      }
    } catch (_) {}
  }
  /// Fetch grade entries for a specific (template, class, subject) — for drill-down
  Future<List<GradeEntry>> getGradeEntriesForSubject({
    required String templateId,
    required String classId,
    required String subjectId,
  }) async {
    try {
      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradesCollection,
        queries: [
          Query.equal('template_id', templateId),
          Query.equal('class_id', classId),
          Query.equal('subject_id', subjectId),
          Query.limit(200),
        ],
      );

      // Resolve student names + roll numbers
      final List<GradeEntry> entries = [];
      for (final doc in response.documents) {
        final data = doc.data;
        String studentName = data['student_id']?.toString() ?? '—';
        String rollNumber = '';
        try {
          final profile = await databases.listDocuments(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.profilesCollection,
            queries: [
              Query.equal(r'$id', data['student_id']),
              Query.limit(1),
            ],
          );
          if (profile.documents.isNotEmpty) {
            studentName = profile.documents.first.data['full_name']?.toString() ?? studentName;
            rollNumber = profile.documents.first.data['enrollment_number']?.toString() ?? '';
          }
        } catch (_) {
          // Try students collection fallback
          try {
            final stu = await databases.listDocuments(
              databaseId: AppwriteConstants.databaseId,
              collectionId: AppwriteConstants.studentsCollection,
              queries: [
                Query.equal('profile_id', data['student_id']),
                Query.limit(1),
              ],
            );
            if (stu.documents.isNotEmpty) {
              studentName = stu.documents.first.data['full_name']?.toString() ?? studentName;
              rollNumber = stu.documents.first.data['enrollment_number']?.toString() ?? '';
            }
          } catch (_) {}
        }

        entries.add(GradeEntry(
          id: doc.$id,
          studentId: data['student_id']?.toString(),
          studentName: studentName,
          rollNumber: rollNumber,
          templateId: data['template_id']?.toString(),
          status: data['status']?.toString(),
          regulation: data['regulation']?.toString(),
          subjectName: subjectId,
          grade: data['grade']?.toString() ?? 'F',
          score: double.tryParse(data['score'].toString()) ?? 0.0,
          maxScore: double.tryParse(data['max_score'].toString()) ?? 100.0,
          examType: data['exam_type']?.toString() ?? 'Exam',
          examTypeKey: data['exam_type_key']?.toString(),
          credits: int.tryParse(data['credits']?.toString() ?? '') ?? 3,
          componentsJson: data['components_json']?.toString(),
          isAbsent: data['is_absent'] as bool? ?? false,
          classId: data['class_id']?.toString(),
        ));
      }
      return entries;
    } catch (_) {
      return [];
    }
  }

  // legacy getPendingGrades (kept for notifications tab)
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
      return response.documents.map((doc) {
        final data = doc.data;
        return GradeEntry(
          id: doc.$id,
          studentId: data['student_id']?.toString(),
          studentName: data['student_id']?.toString() ?? '—',
          templateId: data['template_id']?.toString(),
          status: data['status']?.toString(),
          regulation: data['regulation']?.toString(),
          subjectName: data['subject_id']?.toString() ?? '—',
          grade: data['grade']?.toString() ?? 'F',
          score: double.tryParse(data['score'].toString()) ?? 0.0,
          maxScore: double.tryParse(data['max_score'].toString()) ?? 100.0,
          examType: data['exam_type']?.toString() ?? 'Exam',
          examTypeKey: data['exam_type_key']?.toString(),
          credits: int.tryParse(data['credits']?.toString() ?? '') ?? 3,
          componentsJson: data['components_json']?.toString(),
          isAbsent: data['is_absent'] as bool? ?? false,
          classId: data['class_id']?.toString(),
        );
      }).toList();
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

  // Legacy dashboard (kept for backward compat)
  Future<List<SubjectSubmissionSummary>> getSubmissionDashboard() async {
    return [];
  }
}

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
