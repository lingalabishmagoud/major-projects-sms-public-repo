import 'package:appwrite/appwrite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:shared/src/models/student_stats.dart';
import 'package:shared/src/models/announcement.dart';
import 'package:shared/src/services/auth_service.dart';

class StudentRepository {
  final Databases _databases;

  StudentRepository(this._databases);

  // Fetch dashboard stats
  Future<StudentStats> getStudentStats(String userId) async {
    try {
      // Find the student record by profile_id
      final studentResp = await _databases.listDocuments(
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
      final attendanceTotal = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.attendanceCollection,
        queries: [Query.equal('student_id', studentId), Query.limit(1000)],
      );
      final attendancePresent = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.attendanceCollection,
        queries: [
          Query.equal('student_id', studentId),
          Query.equal('status', 'present'),
          Query.limit(1000),
        ],
      );
      final totalA = attendanceTotal.total;
      final presentA = attendancePresent.total;
      final attPct = totalA == 0 ? 1.0 : presentA / totalA;

      // Get CGPA
      final gradesList = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.gradesCollection,
        queries: [Query.equal('student_id', studentId), Query.limit(1000)],
      );
      double cgpa = 0.0;
      if (gradesList.documents.isNotEmpty) {
        double totalPercent = 0;
        for (final doc in gradesList.documents) {
          final double s = double.tryParse(doc.data['score'].toString()) ?? 0;
          final double m =
              double.tryParse(doc.data['max_score'].toString()) ?? 100;
          totalPercent += (m > 0) ? (s / m) : 0;
        }
        cgpa = (totalPercent / gradesList.documents.length) * 4.0;
      }

      // Next class (simplified: get first schedule)
      final classSch = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classSchedulesCollection,
        queries: [Query.limit(1)],
      );

      // Latest announcement
      final ann = await _databases.listDocuments(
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
      final response = await _databases.listDocuments(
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
  
  // Fetch attendance records
  Future<List<Map<String, dynamic>>> getAttendanceRecords(String userId) async {
    try {
      final studentResp = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.studentsCollection,
        queries: [Query.equal('profile_id', userId), Query.limit(1)],
      );

      if (studentResp.documents.isEmpty) return [];

      final studentId = studentResp.documents.first.$id;
      final response = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.attendanceCollection,
        queries: [Query.equal('student_id', studentId), Query.limit(1000)],
      );
      
      final subjectsResp = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.subjectsCollection,
      );
      final subjectsMap = { for (var doc in subjectsResp.documents) doc.$id : doc.data['name'] };
      
      return response.documents.map((doc) {
         final data = doc.data;
         return {
           'date': data['date'] ?? '',
           'status': data['status'] ?? 'absent',
           'subject_id': data['subject_id'] ?? '',
           'subject_name': subjectsMap[data['subject_id']] ?? 'Unknown Subject',
         };
      }).toList();
    } catch (e) {
      return [];
    }
  }
}

final studentRepositoryProvider = Provider<StudentRepository>((ref) {
  return StudentRepository(ref.watch(appwriteDatabasesProvider));
});
