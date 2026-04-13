import 'package:appwrite/appwrite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:shared/src/models/system_stats.dart';
import 'package:shared/src/models/app_user.dart';
import 'package:shared/src/services/auth_service.dart';

class AdminRepository {
  final Databases _databases;
  final Account _account;

  AdminRepository(this._databases, this._account);

  Databases get databases => _databases;
  Account get account => _account;

  Future<SystemStats> getSystemStats() async {
    try {
      final studentList = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.equal('role', 'student'), Query.equal('is_active', true), Query.limit(1000)],
      );
      final teacherList = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.equal('role', 'teacher'), Query.limit(1000)],
      );
      final allList = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.limit(1000)],
      );

      return SystemStats(
        totalStudents: studentList.total,
        totalTeachers: teacherList.total,
        totalUsers: allList.total,
        activeNow: 1,
      );
    } catch (e) {
      return SystemStats(
        totalStudents: 0,
        totalTeachers: 0,
        totalUsers: 0,
        activeNow: 0,
      );
    }
  }

  Future<List<AppUser>> getAllUsers() async {
    try {
      final response = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [
          Query.orderDesc('\$createdAt'),
          Query.limit(50),
        ],
      );

      return response.documents.map((doc) {
        final e = doc.data;
        return AppUser(
          id: doc.$id,
          email: e['email'] ?? 'No Email',
          fullName: e['full_name'] ?? 'Unknown',
          role: e['role'] ?? 'student',
          subRole: e['sub_role'] ?? 'none',
          isActive: e['is_active'] ?? true,
          classId: e['class_id'],
          createdAt: DateTime.tryParse(doc.$createdAt),
        );
      }).toList();
    } catch (e) {
      return [
        AppUser(id: '1', email: 'admin@school.com', fullName: 'Admin User', role: 'admin'),
        AppUser(id: '2', email: 'teacher@school.com', fullName: 'Teacher User', role: 'teacher'),
        AppUser(id: '3', email: 'student@school.com', fullName: 'Student User', role: 'student'),
      ];
    }
  }

  Future<void> createUser({
    required String email,
    required String password,
    required String role,
    required String fullName,
  }) async {
    // Create user account
    final user = await _account.create(
      userId: ID.unique(),
      email: email,
      password: password,
      name: fullName,
    );

    // Create user profile document
    await _databases.createDocument(
      databaseId: AppwriteConstants.databaseId,
      collectionId: AppwriteConstants.profilesCollection,
      documentId: user.$id,
      data: {
        'user_id': user.$id,
        'email': email,
        'full_name': fullName,
        'role': role,
        'is_active': true,
      },
    );
  }

  Future<void> updateUserProfile({
    required String userId,
    required bool isActive,
    required String subRole,
  }) async {
    try {
      await _databases.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        documentId: userId,
        data: {
          'is_active': isActive,
          'sub_role': subRole,
        },
      );
    } catch (e) {
      throw 'Failed to update user profile: $e';
    }
  }

  Future<void> createAnnouncement(
      String title, String content, String? targetRole) async {
    try {
      final user = await _account.get();
      await _databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.announcementsCollection,
        documentId: ID.unique(),
        data: {
          'title': title,
          'content': content,
          'target_role': targetRole == 'all' ? null : targetRole,
          'created_by': user.$id,
        },
      );
    } catch (e) {
      throw 'Failed to create announcement: $e';
    }
  }

  Future<List<Map<String, dynamic>>> getAnnouncements() async {
    try {
      final res = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.announcementsCollection,
        queries: [Query.orderDesc('\$createdAt'), Query.limit(100)],
      );
      return res.documents.map((d) => {'id': d.$id, ...d.data}).toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> updateAnnouncement(String id, String title, String content, String? targetRole) async {
    try {
      await _databases.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.announcementsCollection,
        documentId: id,
        data: {
          'title': title,
          'content': content,
          'target_role': targetRole == 'all' ? null : targetRole,
        },
      );
    } catch(e) {
      throw 'Failed to update announcement: $e';
    }
  }

  Future<void> deleteAnnouncement(String id) async {
    try {
      await _databases.deleteDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.announcementsCollection,
        documentId: id,
      );
    } catch(e) {
      throw 'Failed to delete announcement: $e';
    }
  }

  Future<void> scheduleClass({
    required String classId,
    required String subjectId,
    required String teacherId,
    required String dayOfWeek,
    required String startTime,
    required String endTime,
    required String roomNumber,
  }) async {
    try {
      await _databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classSchedulesCollection,
        documentId: ID.unique(),
        data: {
          'class_id': classId,
          'subject_id': subjectId,
          'teacher_id': teacherId,
          'day_of_week': dayOfWeek,
          'start_time': startTime,
          'end_time': endTime,
          'room_number': roomNumber,
        },
      );
    } catch (e) {
      throw 'Failed to schedule class: $e';
    }
  }

  /// Fetches all attendance records on a specific date across all classes natively
  Future<List<Map<String, dynamic>>> getAttendanceByDate(DateTime date) async {
    try {
      final dateStr = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";

      final res = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.attendanceCollection,
        queries: [
          Query.startsWith('date', dateStr),
          Query.limit(5000), // Note: pagination may be needed for very large schools
        ],
      );

      // We need to resolve class, subject, and student names
      final classRes = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classesCollection,
        queries: [Query.limit(500)],
      );
      final subjRes = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.subjectsCollection,
        queries: [Query.limit(500)],
      );
      final profileRes = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.limit(5000)], // Simple approx matching
      );
      final studRes = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.studentsCollection,
        queries: [Query.limit(5000)],
      );

      final classMap = { for (var d in classRes.documents) d.$id: d.data['name'] ?? 'Class' };
      final subjMap = { for (var d in subjRes.documents) d.$id: d.data['name'] ?? 'Subject' };
      final profileNameMap = { for (var d in profileRes.documents) d.$id: d.data['full_name'] ?? 'Unknown' };
      final studProfileMap = { for (var d in studRes.documents) d.$id: d.data['profile_id'] as String? ?? '' };

      return res.documents.map((doc) {
        final d = doc.data;
        final studentId = d['student_id'] as String? ?? '';
        final profileId = studProfileMap[studentId] ?? '';
        final studentName = profileNameMap[profileId] ?? profileNameMap[studentId] ?? 'Unknown';

        return {
          'id': doc.$id,
          'date': d['date'],
          'status': d['status'],
          'class_id': d['class_id'],
          'subject_id': d['subject_id'],
          'student_id': studentId,
          'student_name': studentName,
          'class_name': classMap[d['class_id']] ?? 'Class',
          'subject_name': subjMap[d['subject_id']] ?? 'Subject',
        };
      }).toList();
    } catch (e) {
      return [];
    }
  }

  /// Fetches an aggregated attendance report for a date range, optionally filtered by class
  Future<List<Map<String, dynamic>>> getAttendanceReport(DateTime start, DateTime end, {String? classId}) async {
    try {
      final startStr = "${start.year}-${start.month.toString().padLeft(2, '0')}-${start.day.toString().padLeft(2, '0')}";
      final endStr = "${end.year}-${end.month.toString().padLeft(2, '0')}-${end.day.toString().padLeft(2, '0')}T23:59:59.999Z";

      final queries = [
        Query.greaterThanEqual('date', startStr),
        Query.lessThanEqual('date', endStr),
        Query.limit(5000),
      ];

      if (classId != null && classId.isNotEmpty) {
        queries.add(Query.equal('class_id', classId));
      }

      final res = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.attendanceCollection,
        queries: queries,
      );

      // Group by student
      final Map<String, Map<String, dynamic>> studStats = {};
      for (var doc in res.documents) {
        final d = doc.data;
        final sid = d['student_id'] as String? ?? '';
        if (sid.isEmpty) continue;
        studStats.putIfAbsent(sid, () => {
          'student_id': sid,
          'total': 0,
          'present': 0,
        });
        studStats[sid]!['total'] = (studStats[sid]!['total'] as int) + 1;
        if (d['status'] == 'present') {
          studStats[sid]!['present'] = (studStats[sid]!['present'] as int) + 1;
        }
      }

      // Fetch resolving details
      final profileRes = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.limit(1000)],
      );
      final studRes = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.studentsCollection,
        queries: [Query.limit(1000)],
      );
      final classRes = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classesCollection,
        queries: [Query.limit(100)],
      );

      final classMap = { for (var d in classRes.documents) d.$id: d.data['name'] ?? 'Class' };
      final profileMap = { for (var d in profileRes.documents) d.$id: d.data };
      final studToProfileMap = { for (var d in studRes.documents) d.$id: d.data['profile_id'] as String? ?? '' };

      final List<Map<String, dynamic>> result = [];
      for (final s in studStats.values) {
        final sid = s['student_id'] as String;
        final pid = studToProfileMap[sid] ?? '';
        final profile = profileMap[pid] ?? {};
        final name = profile['full_name'] ?? 'Unknown';
        final cid = profile['class_id'] ?? '';
        final className = classMap[cid] ?? 'Unknown Class';

        final total = s['total'] as int;
        final present = s['present'] as int;
        s['student_name'] = name;
        s['class_name'] = className;
        s['percentage'] = total == 0 ? 0.0 : present / total;
        result.add(s);
      }

      // Sort by class then name
      result.sort((a, b) {
        int cmp = (a['class_name'] as String).compareTo(b['class_name'] as String);
        if (cmp != 0) return cmp;
        return (a['student_name'] as String).compareTo(b['student_name'] as String);
      });

      return result;
    } catch (e) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getClasses() async {
    try {
      final res = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classesCollection,
        queries: [Query.limit(200)],
      );
      return res.documents
          .map((d) => {'id': d.$id, ...d.data})
          .toList()
        ..sort((a, b) {
          final yearCmp = ((a['year'] ?? 0) as int).compareTo((b['year'] ?? 0) as int);
          if (yearCmp != 0) return yearCmp;
          return ((a['semester'] ?? 0) as int).compareTo((b['semester'] ?? 0) as int);
        });
    } catch (e) {
      return [];
    }
  }

  /// Returns subjects assigned to a specific class (via class_subjects)
  Future<List<Map<String, dynamic>>> getSubjectsForClass(String classId) async {
    try {
      // Query class_subjects for this classId
      final csRes = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classSubjectsCollection,
        queries: [Query.equal('class_id', classId), Query.limit(200)],
      );

      if (csRes.documents.isEmpty) return [];

      // Unique subject IDs
      final subjectIds = csRes.documents
          .map((d) => d.data['subject_id'] as String? ?? '')
          .where((s) => s.isNotEmpty)
          .toSet()
          .toList();

      // Fetch subject details in parallel
      final subjectFutures = subjectIds.map((sid) => _databases
          .getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.subjectsCollection,
            documentId: sid,
          )
          .catchError((_) => null));
      final subjectDocs = await Future.wait(subjectFutures);

      final List<Map<String, dynamic>> subjects = [];
      for (int i = 0; i < subjectIds.length; i++) {
        final doc = subjectDocs[i];
        if (doc == null) continue;
        subjects.add({
          'subject_id': subjectIds[i],
          'name': doc.data['name'] ?? 'Unknown',
          'code': doc.data['code'] ?? '',
          'type': doc.data['type'] ?? '',
        });
      }
      subjects.sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));
      return subjects;
    } catch (e) {
      return [];
    }
  }

  /// Returns per-student attendance summary for a given class & subject,
  /// sorted by enrollment number (roll number).
  Future<List<Map<String, dynamic>>> getAttendanceBySubject(
      String classId, String subjectId) async {
    try {
      // Fetch all attendance docs for this class+subject
      final attRes = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.attendanceCollection,
        queries: [
          Query.equal('class_id', classId),
          Query.equal('subject_id', subjectId),
          Query.limit(5000),
        ],
      );

      if (attRes.documents.isEmpty) return [];

      // Group by student_id
      final Map<String, Map<String, dynamic>> stats = {};
      for (final doc in attRes.documents) {
        final d = doc.data;
        final sid = d['student_id'] as String? ?? '';
        if (sid.isEmpty) continue;
        stats.putIfAbsent(sid, () => {'student_id': sid, 'total': 0, 'present': 0});
        stats[sid]!['total'] = (stats[sid]!['total'] as int) + 1;
        if (d['status'] == 'present') {
          stats[sid]!['present'] = (stats[sid]!['present'] as int) + 1;
        }
      }

      // Resolve student names and roll numbers
      final studentsRes = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.studentsCollection,
        queries: [Query.limit(1000)],
      );
      final profilesRes = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.equal('class_id', classId), Query.equal('role', 'student'), Query.limit(1000)],
      );

      final studToProfile = {for (var d in studentsRes.documents) d.$id: d.data['profile_id'] as String? ?? ''};
      final studToEnrollment = {for (var d in studentsRes.documents) d.$id: d.data['enrollment_number'] as String? ?? 'N/A'};
      final profileName = {for (var d in profilesRes.documents) d.$id: d.data['full_name'] as String? ?? 'Unknown'};

      final List<Map<String, dynamic>> result = [];
      for (final s in stats.values) {
        final sid = s['student_id'] as String;
        final pid = studToProfile[sid] ?? '';
        final name = profileName[pid] ?? profileName[sid] ?? 'Unknown';
        final roll = studToEnrollment[sid] ?? 'N/A';
        final total = s['total'] as int;
        final present = s['present'] as int;
        result.add({
          'student_id': sid,
          'name': name,
          'roll': roll,
          'total': total,
          'present': present,
          'absent': total - present,
          'percentage': total == 0 ? 0.0 : present / total,
        });
      }

      // Sort by roll number
      result.sort((a, b) => (a['roll'] as String).compareTo(b['roll'] as String));
      return result;
    } catch (e) {
      return [];
    }
  }
}

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(
    ref.watch(appwriteDatabasesProvider),
    ref.watch(appwriteAccountProvider),
  );
});
