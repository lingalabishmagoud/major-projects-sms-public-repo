import 'package:appwrite/appwrite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:shared/src/models/student_stats.dart';
import 'package:shared/src/models/announcement.dart';
import 'package:shared/src/services/auth_service.dart';

class StudentRepository {
  final Databases databases;

  StudentRepository(this.databases);

  // Fetch dashboard stats
  Future<StudentStats> getStudentStats(String userId) async {
    try {
      final studentResp = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.studentsCollection,
        queries: [Query.equal('profile_id', userId), Query.limit(1)],
      );

      if (studentResp.documents.isEmpty) {
        return StudentStats(
          attendancePercentage: 1.0,
          cgpa: 0.0,
          nextClassName: 'Awaiting Schedule',
          nextClassTime: '',
          recentAnnouncementTitle: 'Welcome to the portal!',
        );
      }

      final studentId = studentResp.documents.first.$id;

      // Get attendance percent
      final attendanceTotal = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.attendanceCollection,
        queries: [Query.equal('student_id', studentId), Query.limit(1000)],
      );
      int presentA = 0;
      for (final doc in attendanceTotal.documents) {
        if (doc.data['status'] == 'present') presentA++;
      }
      final totalA = attendanceTotal.total;
      final attPct = totalA == 0 ? 1.0 : presentA / totalA;

      // Get CGPA
      final gradesList = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradesCollection,
        queries: [Query.equal('student_id', studentId), Query.limit(1000)],
      );
      double cgpa = 0.0;
      if (gradesList.documents.isNotEmpty) {
        double totalPoints = 0;
        int totalCredits = 0;
        for (final doc in gradesList.documents) {
          if (doc.data['status'] != 'published') continue;
          final String grade = doc.data['grade']?.toString() ?? 'F';
          final int credits = int.tryParse(doc.data['credits']?.toString() ?? '') ?? 3;
          double points = 0;
          switch (grade) {
            case 'O': points = 10; break;
            case 'A+': points = 9; break;
            case 'A': points = 8; break;
            case 'B+': points = 7; break;
            case 'B': points = 6; break;
            case 'C': points = 5; break;
            case 'P': points = 4; break;
            default: points = 0; break;
          }
          totalPoints += (points * credits);
          totalCredits += credits;
        }
        if (totalCredits > 0) cgpa = totalPoints / totalCredits;
      }

      // Next class (simplified: get first schedule)
      final classSch = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classSchedulesCollection,
        queries: [Query.limit(1)],
      );

      // Latest announcement
      final ann = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.announcementsCollection,
        queries: [Query.orderDesc('\$createdAt'), Query.limit(1)],
      );

      String nextClassName = 'No Classes Scheduled';
      String nextClassTime = '';
      if (classSch.documents.isNotEmpty) {
        final schedule = classSch.documents.first.data;
        nextClassName = schedule['subject_id'] ?? 'Unknown Subject';
        nextClassTime = schedule['start_time']?.toString().substring(0, 5) ?? '';
      }

      return StudentStats(
        attendancePercentage: attPct,
        cgpa: double.parse(cgpa.toStringAsFixed(2)),
        nextClassName: nextClassName,
        nextClassTime: nextClassTime,
        recentAnnouncementTitle: ann.documents.isNotEmpty
            ? ann.documents.first.data['title'] ?? 'No new announcements'
            : 'No new announcements',
      );
    } catch (e) {
      throw Exception('Failed to load student stats: $e');
    }
  }

  // Fetch all announcements
  Future<List<Announcement>> getAnnouncements() async {
    try {
      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.announcementsCollection,
        queries: [Query.orderDesc('\$createdAt'), Query.limit(50)],
      );
      return response.documents.map((doc) {
        final e = doc.data;
        return Announcement.fromJson({
          'id': doc.$id,
          'title': e['title'],
          'content': e['content'],
          'target_role': e['target_role'],
          'created_by': e['created_by'],
          'created_at': doc.$createdAt,
        });
      }).toList();
    } catch (e) {
      return [];
    }
  }

  /// Returns the student document ID for the given profile userId.
  Future<String?> _getStudentId(String userId) async {
    try {
      final resp = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.studentsCollection,
        queries: [Query.equal('profile_id', userId), Query.limit(1)],
      );
      if (resp.documents.isEmpty) return null;
      return resp.documents.first.$id;
    } catch (_) {
      return null;
    }
  }

  /// Fetches a subject id → name map for resolving subject names.
  Future<Map<String, String>> _getSubjectsMap() async {
    try {
      final resp = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.subjectsCollection,
        queries: [Query.limit(500)],
      );
      return {for (var doc in resp.documents) doc.$id: doc.data['name']?.toString() ?? doc.$id};
    } catch (_) {
      return {};
    }
  }

  /// Fetch all attendance records for this student, enriched with subject names.
  /// Tries multiple ID fallbacks to handle profile_id ↔ student_id mismatches.
  Future<List<Map<String, dynamic>>> getAttendanceRecords(String userId) async {
    try {
      // Collect all possible IDs that this student might be stored under
      final idsToTry = <String>{};

      // 1. Look up the student doc for this profile
      try {
        final resp = await databases.listDocuments(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.studentsCollection,
          queries: [Query.equal('profile_id', userId), Query.limit(1)],
        );
        if (resp.documents.isNotEmpty) {
          idsToTry.add(resp.documents.first.$id); // student doc ID
          final pid = resp.documents.first.data['profile_id'];
          if (pid != null) idsToTry.add(pid as String); // profile_id stored
        }
      } catch (_) {}

      // 2. userId itself as fallback
      idsToTry.add(userId);

      if (idsToTry.isEmpty) return [];

      // Query attendance for each candidate ID safely
      final subjectsMap = await _getSubjectsMap();
      final seen = <String>{};
      final List<Map<String, dynamic>> result = [];

      for (final sid in idsToTry) {
        try {
          final response = await databases.listDocuments(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.attendanceCollection,
            queries: [
              Query.equal('student_id', sid),
              Query.limit(1000),
            ],
          );
          for (final doc in response.documents) {
            if (seen.contains(doc.$id)) continue;
            seen.add(doc.$id);
            final data = doc.data;
            final rawDate = data['date']?.toString() ?? '';
            final resolvedDate =
                rawDate.isNotEmpty ? rawDate : doc.$createdAt;
            result.add({
              'id': doc.$id,
              'date': resolvedDate,
              'status': data['status'] ?? 'absent',
              'subject_id': data['subject_id'] ?? '',
              'class_id': data['class_id'] ?? '',
              'session_id': data['session_id'] ?? '',
              'subject_name':
                  subjectsMap[data['subject_id']] ?? 'Unknown Subject',
            });
          }
        } catch (_) {
          // This ID had no records or query failed — try next
          continue;
        }
      }

      // Sort by date descending (newest first)
      result.sort((a, b) {
        final da = a['date'] as String;
        final db = b['date'] as String;
        return db.compareTo(da);
      });

      return result;
    } catch (e) {
      return [];
    }
  }


  /// Returns subject-wise attendance stats.
  /// Map: subjectId → {total, present, absent, percentage, name, can_skip, needs_more}
  Future<Map<String, Map<String, dynamic>>> getSubjectWiseAttendance(String userId) async {
    final records = await getAttendanceRecords(userId);
    final Map<String, Map<String, dynamic>> stats = {};
    for (final r in records) {
      final sid = r['subject_id'] as String;
      if (sid.isEmpty) continue;
      stats.putIfAbsent(sid, () => {
        'subject_id': sid,
        'name': r['subject_name'],
        'total': 0,
        'present': 0,
      });
      stats[sid]!['total'] = (stats[sid]!['total'] as int) + 1;
      if (r['status'] == 'present') {
        stats[sid]!['present'] = (stats[sid]!['present'] as int) + 1;
      }
    }
    // Compute derived fields
    for (final entry in stats.values) {
      final total = entry['total'] as int;
      final present = entry['present'] as int;
      final pct = total == 0 ? 0.0 : present / total;
      entry['percentage'] = pct;
      entry['absent'] = total - present;
      if (pct >= 0.75) {
        // How many periods can be skipped while staying ≥75%
        // floor((present - 0.75 * total) / 0.25)
        entry['can_skip'] = ((present - 0.75 * total) / 0.25).floor().clamp(0, 9999);
        entry['needs_more'] = 0;
      } else {
        // How many more classes needed to reach 75%
        // n = ceil((0.75 * total - present) / 0.25)
        entry['can_skip'] = 0;
        entry['needs_more'] = ((0.75 * total - present) / 0.25).ceil().clamp(0, 9999);
      }
    }
    return stats;
  }

  /// Fetch attendance records for this student on a specific calendar date.
  Future<List<Map<String, dynamic>>> getAttendanceRecordsByDate(
      String userId, DateTime date) async {
    final all = await getAttendanceRecords(userId);
    return all.where((r) {
      try {
        final d = DateTime.parse(r['date'].toString()).toLocal();
        return d.year == date.year && d.month == date.month && d.day == date.day;
      } catch (_) {
        return false;
      }
    }).toList();
  }
}

final studentRepositoryProvider = Provider<StudentRepository>((ref) {
  return StudentRepository(ref.watch(appwriteDatabasesProvider));
});
