import 'package:appwrite/appwrite.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:shared/src/models/timetable_entry.dart';

extension TeacherRepositoryTimetable on TeacherRepository {
  Future<List<TimetableEntry>> getTimetable(String userId, {String? targetTeacherId}) async {
    try {
      final databases = Databases(Client()
          .setEndpoint(AppwriteConstants.endpoint)
          .setProject(AppwriteConstants.projectId));

      // Resolve the actual teacher ID from the profile/auth user ID
      String tId = targetTeacherId ?? userId;
      if (targetTeacherId == null) {
        try {
          // get profile ID
          String profileId = userId;
          try {
            final profile = await databases.getDocument(databaseId: AppwriteConstants.databaseId, collectionId: AppwriteConstants.profilesCollection, documentId: userId);
            profileId = profile.$id;
          } catch (_) {}
          
          final tMatch = await databases.listDocuments(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.teachersCollection,
            queries: [Query.equal('profile_id', profileId), Query.limit(1)],
          );
          if (tMatch.documents.isNotEmpty) {
            tId = tMatch.documents.first.$id;
          }
        } catch (_) {}
      }

      // Fetch class schedules for this teacher
      final response = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.classSchedulesCollection,
        queries: [
          Query.equal('teacher_id', tId),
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

        // Fetch class name (in teacher timetable, we show class instead of teacher)
        String className = 'Unknown Class';
        try {
           final cls = await databases.getDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.classesCollection,
            documentId: data['class_id'],
          );
          className = cls.data['name'] ?? className;
        } catch (_) {}

        entries.add(TimetableEntry(
          id: doc.$id,
          subjectName: subjectName, // Or we could put the class name here, but let's stick to subjectName and put class in teacherName.
          startTime: data['start_time']?.toString().substring(0, 5) ?? '',
          endTime: data['end_time'] != null
              ? data['end_time'].toString().substring(0, 5)
              : '',
          roomNumber: data['room_number'] ?? 'TBD',
          dayOfWeek: data['day_of_week'] ?? '',
          teacherName: 'Class: $className', // Abuse teacherName property to display Class on teacher's UI
        ));
      }
      return entries;
    } catch (e) {
      return [];
    }
  }
}
