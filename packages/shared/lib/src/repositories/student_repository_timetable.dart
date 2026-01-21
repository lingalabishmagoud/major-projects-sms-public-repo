import 'package:shared/shared.dart';
import 'package:shared/src/models/timetable_entry.dart';

extension StudentRepositoryTimetable on StudentRepository { // Kept separate for organization
  Future<List<TimetableEntry>> getTimetable(String userId) async {
    try {
      // Fetch from the real 'class_schedule' table
      // In a real sophisticated app, we would JOIN on enrollments.
      // For this MVP, we are showing the GLOBAL schedule (or simple filtered list).
      final response = await supabase
          .from('class_schedule')
          .select()
          .order('day_of_week') // Rough ordering
          .order('start_time');
      
      return (response as List).map((e) => TimetableEntry(
        id: e['id'],
        subjectName: e['subject_name'],
        startTime: e['start_time'],
        endTime: '', // Simplified table didn't have end time column for MVP
        roomNumber: e['room_number'] ?? 'TBD',
        dayOfWeek: e['day_of_week'],
        teacherName: 'TBD', // Simplified
      )).toList();
    } catch (e) {
      // Return empty if failure
      return [];
    }
  }
  
  // Getter helper since we can't add fields in extension, we use the public client getter
  SupabaseClient get supabase => Supabase.instance.client;
}
