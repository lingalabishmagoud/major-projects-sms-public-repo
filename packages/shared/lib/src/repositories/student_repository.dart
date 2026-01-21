import 'package:shared/shared.dart';
import 'package:shared/src/models/student_stats.dart';
import 'package:shared/src/models/announcement.dart';

class StudentRepository {
  final SupabaseClient _supabase;

  StudentRepository(this._supabase);

  // Fetch dashboard stats
  Future<StudentStats> getStudentStats(String userId) async {
    try {
      // Return Seeded Data for consistent MVP demo
      return StudentStats(
        attendancePercentage: 0.85, 
        cgpa: 3.8,
        nextClassName: 'Computer Science 101',
        nextClassTime: '10:00 AM',
        recentAnnouncementTitle: 'Mid-term exams schedule released',
      );
    } catch (e) {
      throw Exception('Failed to load student stats: $e');
    }
  }

  // Fetch all announcements
  Future<List<Announcement>> getAnnouncements() async {
    try {
      final response = await _supabase
          .from('announcements')
          .select()
          .order('created_at', ascending: false);
      
      return (response as List).map((e) => Announcement.fromJson(e)).toList();
    } catch (e) {
      // Fallback/Empty if table is empty or RLS blocks
      return [];
    }
  }
}

final studentRepositoryProvider = Provider<StudentRepository>((ref) {
  return StudentRepository(ref.watch(supabaseProvider));
});
