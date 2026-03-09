import 'package:shared/shared.dart';
import 'package:shared/src/models/timetable_entry.dart';

extension StudentRepositoryTimetable on StudentRepository { // Kept separate for organization
  Future<List<TimetableEntry>> getTimetable(String userId) async {
    try {
      // Fetch from the real 'class_schedule' table
      // In a real sophisticated app, we would JOIN on enrollments.
      // For this MVP, we are showing the GLOBAL schedule (or simple filtered list).
      final supabase = Supabase.instance.client;
      // Fetch student profile class_id
      final profileResp = await supabase.from('profiles').select('class_id').eq('id', userId).maybeSingle();
      if (profileResp == null || profileResp['class_id'] == null) return [];

      final classId = profileResp['class_id'];

      final response = await supabase
          .from('class_schedules')
          .select('*, subjects!inner(name), teachers!inner(profiles!inner(full_name))')
          .eq('class_id', classId)
          .order('day_of_week')
          .order('start_time');
      
      return (response as List).map((e) {
        final subjectName = e['subjects']['name'] ?? 'Unknown Subject';
        final teacherName = e['teachers']['profiles']['full_name'] ?? 'TBD';
        
        return TimetableEntry(
          id: e['id'],
          subjectName: subjectName,
          startTime: e['start_time'].toString().substring(0, 5), // Format HH:MM
          endTime: e['end_time'] != null ? e['end_time'].toString().substring(0, 5) : '',
          roomNumber: e['room_number'] ?? 'TBD',
          dayOfWeek: e['day_of_week'],
          teacherName: teacherName,
        );
      }).toList();
    } catch (e) {
      // Return empty if failure
      return [];
    }
  }
  
  // Getter helper since we can't add fields in extension, we use the public client getter
  SupabaseClient get supabase => Supabase.instance.client;
}
