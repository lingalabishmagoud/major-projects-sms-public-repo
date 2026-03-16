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

  // Get subjects assigned to this teacher
  Future<List<AssignedSubject>> getAssignedSubjects(String teacherId) async {
    try {
      // Find the teacher record
      final teacherResp = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.teachersCollection,
        queries: [Query.equal('profile_id', teacherId), Query.limit(1)],
      );
      if (teacherResp.documents.isEmpty) return [];

      final tId = teacherResp.documents.first.$id;

      // Get class_subjects for this teacher
      final response = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classSubjectsCollection,
        queries: [Query.equal('teacher_id', tId), Query.limit(100)],
      );

      final List<AssignedSubject> subjects = [];
      for (final row in response.documents) {
        final data = row.data;

        // Fetch subject info
        String subjectName = 'Unknown';
        String subjectCode = 'N/A';
        try {
          final subject = await _databases.getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.subjectsCollection,
            documentId: data['subject_id'],
          );
          subjectName = subject.data['name'] ?? subjectName;
          subjectCode = subject.data['code'] ?? subjectCode;
        } catch (_) {}

        // Fetch class info
        String className = 'Unknown Class';
        String classId = data['class_id'] ?? '';
        try {
          final aClass = await _databases.getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.classesCollection,
            documentId: classId,
          );
          className = aClass.data['name'] ?? className;
        } catch (_) {}

        // Count students in class
        int count = 0;
        try {
          final studentsInClass = await _databases.listDocuments(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.profilesCollection,
            queries: [
              Query.equal('class_id', classId),
              Query.equal('role', 'student'),
              Query.limit(1000),
            ],
          );
          count = studentsInClass.total;
        } catch (_) {}

        // Get schedule
        String roomNumber = 'TBD';
        String timeSlot = 'TBD';
        try {
          final scheduleResp = await _databases.listDocuments(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.classSchedulesCollection,
            queries: [
              Query.equal('subject_id', data['subject_id']),
              Query.equal('class_id', classId),
              Query.limit(1),
            ],
          );
          if (scheduleResp.documents.isNotEmpty) {
            final sched = scheduleResp.documents.first.data;
            roomNumber = sched['room_number'] ?? 'TBD';
            timeSlot =
                '${sched['day_of_week']} ${sched['start_time']?.toString().substring(0, 5) ?? ''}';
          }
        } catch (_) {}

        subjects.add(AssignedSubject(
          id: row.$id,
          subjectId: data['subject_id'] ?? '',
          name: '$subjectName - $className',
          code: subjectCode,
          studentCount: count,
          roomNumber: roomNumber,
          timeSlot: timeSlot,
          classId: classId,
          className: className,
        ));
      }
      return subjects;
    } catch (e) {
      return [];
    }
  }

  // Get students enrolled in a specific class
  Future<List<EnrolledStudent>> getEnrolledStudents(String classSubjectId) async {
    try {
      // Get the class_id from class_subjects
      final classSubj = await _databases.getDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classSubjectsCollection,
        documentId: classSubjectId,
      );
      final classId = classSubj.data['class_id'];

      // Fetch profiles in that class with role=student
      final response = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [
          Query.equal('class_id', classId),
          Query.equal('role', 'student'),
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
           Query.orderDesc('date'),
           Query.limit(500),
        ],
      );

      // Now we need to join student details
      final List<Map<String, dynamic>> finalRecords = [];
      for (var doc in response.documents) {
        final data = doc.data;
        String studentName = 'Unknown Student';
        
        try {
          final studentDoc = await _databases.getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.studentsCollection,
            documentId: data['student_id'],
          );
          final profileId = studentDoc.data['profile_id'];
          final profileDoc = await _databases.getDocument(
             databaseId: AppwriteConstants.databaseId,
             collectionId: AppwriteConstants.profilesCollection,
             documentId: profileId,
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
