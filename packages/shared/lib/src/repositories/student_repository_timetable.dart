import 'package:appwrite/appwrite.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:shared/src/models/timetable_entry.dart';

extension StudentRepositoryTimetable on StudentRepository {
  Future<List<TimetableEntry>> getTimetable(String userId) async {
    try {
      final databases = Databases(Client()
          .setEndpoint(AppwriteConstants.endpoint)
          .setProject(AppwriteConstants.projectId));

      // Fetch student profile to get class_id
      final profileResp = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.profilesCollection,
        queries: [Query.equal('\$id', userId), Query.limit(1)],
      );

      if (profileResp.documents.isEmpty) return [];

      final classId = profileResp.documents.first.data['class_id'];
      if (classId == null) return [];

      // Fetch class schedules for this class
      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classSchedulesCollection,
        queries: [
          Query.equal('class_id', classId),
          Query.orderAsc('day_of_week'),
          Query.orderAsc('start_time'),
          Query.limit(100),
        ],
      );

      final List<TimetableEntry> entries = [];
      for (final doc in response.documents) {
        final data = doc.data;

        // Fetch subject name
        String subjectName = 'Unknown Subject';
        bool subjectExists = false;
        try {
          final subject = await databases.getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.subjectsCollection,
            documentId: data['subject_id'],
          );
          subjectName = subject.data['name'] ?? subjectName;
          subjectExists = true;
        } catch (_) {}

        if (!subjectExists) continue;

        // Fetch teacher name via teacher profile
        String teacherName = 'TBD';
        try {
          final teacher = await databases.getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.teachersCollection,
            documentId: data['teacher_id'],
          );
          final teacherProfileId = teacher.data['profile_id'];
          if (teacherProfileId != null) {
            final teacherProfile = await databases.getDocument(
              databaseId: AppwriteConstants.databaseId,
              collectionId: AppwriteConstants.profilesCollection,
              documentId: teacherProfileId,
            );
            teacherName = teacherProfile.data['full_name'] ?? teacherName;
          }
        } catch (_) {}

        entries.add(TimetableEntry(
          id: doc.$id,
          subjectName: subjectName,
          startTime: data['start_time']?.toString().substring(0, 5) ?? '',
          endTime: data['end_time'] != null
              ? data['end_time'].toString().substring(0, 5)
              : '',
          roomNumber: data['room_number'] ?? 'TBD',
          dayOfWeek: data['day_of_week'] ?? '',
          teacherName: teacherName,
        ));
      }
      return entries;
    } catch (e) {
      return [];
    }
  }
}
