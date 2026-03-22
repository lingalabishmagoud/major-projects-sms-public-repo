import 'package:appwrite/appwrite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:shared/src/models/assigned_subject.dart';
import 'package:shared/src/models/enrolled_student.dart';
import 'package:shared/src/services/auth_service.dart';

class TeacherRepository {
  final Databases _databases;
  final Account _account;

  TeacherRepository(this._databases, this._account);

  Databases get databases => _databases;
  Account get account => _account;

  // Get subjects assigned to this teacher — uses parallel fetches for speed
  Future<List<AssignedSubject>> getAssignedSubjects(String teacherId) async {
    try {
      // Step 1: find the teachers-collection doc for this auth user
      final teacherResp = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.teachersCollection,
        queries: [Query.equal('profile_id', teacherId), Query.limit(1)],
      );

      // Build a list of IDs to try (teachers doc ID + raw profile_id as fallback)
      final List<String> teacherIdsToTry = [];
      if (teacherResp.documents.isNotEmpty) {
        teacherIdsToTry.add(teacherResp.documents.first.$id);
      }

      // If we didn't find anything by profile_id, try by email (accounts created via Admin SDK
      // may have an auth $id that doesn't match the stored profile_id).
      if (teacherResp.documents.isEmpty) {
        try {
          final userAccount = await _account.get();
          final email = userAccount.email;
          if (email.isNotEmpty) {
            final emailResp = await _databases.listDocuments(
              databaseId: AppwriteConstants.databaseId,
              collectionId: AppwriteConstants.teachersCollection,
              queries: [Query.equal('email', email), Query.limit(1)],
            );
            if (emailResp.documents.isNotEmpty) {
              teacherIdsToTry.add(emailResp.documents.first.$id);
            }
          }
        } catch (_) {}
      }

      // Always also try the raw profile/auth id as a fallback (some admins store it directly)
      if (!teacherIdsToTry.contains(teacherId)) {
        teacherIdsToTry.add(teacherId);
      }

      // Step 2: query class_subjects for each candidate id in parallel
      final csResponses = await Future.wait(
        teacherIdsToTry.map((tid) => _databases.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.classSubjectsCollection,
          queries: [Query.equal('teacher_id', tid), Query.limit(100)],
        ).catchError((_) => null)),
      );

      // Merge + deduplicate all class_subject documents
      final Map<String, dynamic> uniqueRows = {};
      for (final resp in csResponses) {
        if (resp == null) continue;
        for (final doc in resp.documents) {
          uniqueRows[doc.$id] = doc;
        }
      }

      if (uniqueRows.isEmpty) return [];

      final rows = uniqueRows.values.toList();

      // Step 3: parallel-fetch all subjects and unique classes needed
      final subjectIds = rows.map((r) => r.data['subject_id'] as String?).whereType<String>().toSet().toList();
      final directClassIds = rows.map((r) => r.data['class_id'] as String?).whereType<String>().where((id) => id.isNotEmpty).toSet().toList();

      // Fetch all subjects in parallel
      final subjectFutures = subjectIds.map((sid) => _databases.getDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.subjectsCollection,
        documentId: sid,
      ).catchError((_) => null));

      // Fetch all direct class IDs in parallel
      final classFutures = directClassIds.map((cid) => _databases.getDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classesCollection,
        documentId: cid,
      ).catchError((_) => null));

      final subjectResults = await Future.wait(subjectFutures);
      final classResults = await Future.wait(classFutures);

      // Build lookup maps
      final Map<String, Map<String, dynamic>> subjectMap = {};
      for (int i = 0; i < subjectIds.length; i++) {
        if (subjectResults[i] != null) {
          subjectMap[subjectIds[i]] = {...subjectResults[i]!.data};
        }
      }

      final Map<String, Map<String, dynamic>> classMap = {};
      for (int i = 0; i < directClassIds.length; i++) {
        if (classResults[i] != null) {
          final doc = classResults[i]!;
          classMap[directClassIds[i]] = {...doc.data, '_id': doc.$id};
        }
      }

      // Step 4: build AssignedSubject list — branch-based classes resolved in parallel
      final List<AssignedSubject> subjects = [];

      // Step 5: for each class, count students + fetch schedule in parallel
      // We defer the async fetching to an array of futures to run everything concurrently

      final List<Future<void>> fetchFutures = [];

      for (final row in rows) {
        final data = row.data;
        final subId = data['subject_id'] as String? ?? '';
        final subInfo = subjectMap[subId];
        final subjectName = subInfo?['name'] ?? 'Unknown';
        final subjectCode = subInfo?['code'] ?? 'N/A';

        // Resolve which classes this row applies to
        List<Map<String, dynamic>> matchingClasses = [];

        if (data['branch'] != null && data['year'] != null && data['semester'] != null) {
          try {
            final classResp = await _databases.listDocuments(
              databaseId: AppwriteConstants.databaseId,
              collectionId: AppwriteConstants.classesCollection,
              queries: [
                Query.equal('branch', data['branch']),
                Query.equal('year', data['year']),
                Query.equal('semester', data['semester']),
                Query.limit(50),
              ],
            );
            matchingClasses = classResp.documents.map((d) => {...d.data, '_id': d.$id}).toList();
          } catch (_) {}
        }

        final directClassId = data['class_id'] as String? ?? '';
        if (directClassId.isNotEmpty) {
          final alreadyHas = matchingClasses.any((c) => (c['_id'] ?? c['\$id']) == directClassId);
          if (!alreadyHas) {
            if (classMap.containsKey(directClassId)) {
              matchingClasses.add({...classMap[directClassId]!, '_id': directClassId});
            } else {
              try {
                final doc = await _databases.getDocument(
                  databaseId: AppwriteConstants.databaseId,
                  collectionId: AppwriteConstants.classesCollection,
                  documentId: directClassId,
                );
                matchingClasses.add({...doc.data, '_id': doc.$id});
              } catch (_) {}
            }
          }
        }

        for (final classData in matchingClasses) {
          final classId = (classData['_id'] ?? classData['\$id'] ?? '') as String;
          final className = classData['name'] ?? 'Unknown Class';
          if (classId.isEmpty) continue;

          fetchFutures.add((() async {
            final results = await Future.wait([
              _databases.listDocuments(
                databaseId: AppwriteConstants.databaseId,
                collectionId: AppwriteConstants.profilesCollection,
                queries: [Query.equal('class_id', classId), Query.equal('role', 'student'), Query.equal('is_active', true), Query.limit(1)],
              ).catchError((_) => null),
              _databases.listDocuments(
                databaseId: AppwriteConstants.databaseId,
                collectionId: AppwriteConstants.classSchedulesCollection,
                queries: [Query.equal('subject_id', subId), Query.equal('class_id', classId), Query.limit(1)],
              ).catchError((_) => null),
            ]);

            final countResp = results[0];
            final schedResp = results[1];

            int count = countResp?.total ?? 0;
            String roomNumber = 'TBD';
            String timeSlot = 'TBD';
            if (schedResp != null && schedResp.documents.isNotEmpty) {
              final sched = schedResp.documents.first.data;
              roomNumber = sched['room_number'] ?? 'TBD';
              final st = sched['start_time']?.toString() ?? '';
              timeSlot = '${sched['day_of_week'] ?? ''} ${st.length >= 5 ? st.substring(0, 5) : st}';
            }

            subjects.add(AssignedSubject(
              id: row.$id,
              subjectId: subId,
              name: '$subjectName - $className',
              code: subjectCode,
              studentCount: count,
              roomNumber: roomNumber,
              timeSlot: timeSlot,
              classId: classId,
              className: className,
              year: classData['year'] as int?,
              semester: classData['semester'] as int?,
              type: subInfo?['type'] as String?,
            ));
          })());
        }
      }

      await Future.wait(fetchFutures);

      return subjects;
    } catch (e) {
      print('[TeacherRepo] getAssignedSubjects error: $e');
      return [];
    }
  }

  // Get students enrolled in a specific class
  Future<List<EnrolledStudent>> getEnrolledStudents(String classId) async {
    try {
      // Fetch profiles in that class with role=student
      final response = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [
          Query.equal('class_id', classId),
          Query.equal('role', 'student'),
          Query.equal('is_active', true),
          Query.limit(200),
        ],
      );

      final List<EnrolledStudent> students = [];
      for (final profile in response.documents) {
        String enrollmentNumber = 'N/A';
        String studentId = profile.$id; // Default to profile id if not found

        try {
          final studentResp = await _databases.listDocuments(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.studentsCollection,
            queries: [Query.equal('profile_id', profile.$id), Query.limit(1)],
          );
          if (studentResp.documents.isNotEmpty) {
            studentId = studentResp.documents.first.$id;
            enrollmentNumber =
                studentResp.documents.first.data['enrollment_number'] ??
                    'N/A';
          }
        } catch (_) {}

        students.add(EnrolledStudent(
          id: studentId,
          name: profile.data['full_name'] ?? 'Unknown',
          enrollmentNumber: enrollmentNumber,
        ));
      }
      return students;
    } catch (e) {
      print('getEnrolledStudents err $e');
      return [];
    }
  }

  // Mark Attendance
  Future<void> markAttendance(List<Map<String, dynamic>> records) async {
    try {
      for (final record in records) {
        await _databases.createDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.attendanceCollection,
          documentId: ID.unique(),
          data: record,
        );
      }
    } catch (e) {
      throw 'Failed to mark attendance: $e';
    }
  }

  // Get attendance history
  Future<List<Map<String, dynamic>>> getAttendanceHistory(String subjectId) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.attendanceCollection,
        queries: [
           Query.equal('subject_id', subjectId),
           Query.limit(500),
        ],
      );

      // Now we need to join student details
      final List<Map<String, dynamic>> finalRecords = [];
      for (var doc in response.documents) {
        final data = doc.data;
        String studentName = 'Unknown Student';
        try {
          final profileDoc = await _databases.getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.profilesCollection,
            documentId: data['student_id'],
          );
          studentName = profileDoc.data['full_name'] ?? 'Unknown Student';
        } catch (_) {}

        finalRecords.add({
          'id': doc.$id,
          'date': data['date'] ?? '',
          'status': data['status'] ?? 'absent',
          'studentName': studentName,
        });
      }
      return finalRecords;
    } catch (e) {
      return [];
    }
  }

  // Get aggregated attendance stat (present / total)
  Future<String> getSubjectAttendanceStats(String subjectId) async {
    try {
      final response = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.attendanceCollection,
        queries: [
          Query.equal('subject_id', subjectId),
          Query.limit(500), // Get all records conceptually for this subject
        ],
      );

      if (response.documents.isEmpty) return "No Data";

      int present = 0;
      int total = response.documents.length;
      
      for (final doc in response.documents) {
        if (doc.data['status'] == 'present') {
          present++;
        }
      }

      double pct = (present / total) * 100;
      return "${pct.toStringAsFixed(1)}%";
    } catch (e) {
      return "0.0%";
    }
  }

  // Assign Grade
  Future<void> assignGrade({
    required String studentId,
    required String subjectId,
    required double score,
    required double maxScore,
    required String examType,
  }) async {
    try {
      await _databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradesCollection,
        documentId: ID.unique(),
        data: {
          'student_id': studentId,
          'subject_id': subjectId,
          'score': score,
          'max_score': maxScore,
          'exam_type': examType,
          'grade': _calculateLetterGrade(score, maxScore),
        },
      );
    } catch (e) {
      throw 'Failed to save grade: $e';
    }
  }

  String _calculateLetterGrade(double score, double max) {
    final percentage = (score / max) * 100;
    if (percentage >= 90) return 'A';
    if (percentage >= 80) return 'B';
    if (percentage >= 70) return 'C';
    if (percentage >= 60) return 'D';
    return 'F';
  }
}

final teacherRepositoryProvider = Provider<TeacherRepository>((ref) {
  return TeacherRepository(
    ref.watch(appwriteDatabasesProvider),
    ref.watch(appwriteAccountProvider),
  );
});
