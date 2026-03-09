import 'package:shared/shared.dart';
import 'package:shared/src/models/student_stats.dart';
import 'package:shared/src/models/announcement.dart';

class StudentRepository {
  final SupabaseClient _supabase;

  StudentRepository(this._supabase);

  // Fetch dashboard stats
  Future<StudentStats> getStudentStats(String userId) async {
    try {
      final studentResp = await _supabase.from('students').select('id, profiles!inner(class_id)').eq('profile_id', userId).maybeSingle();
      if (studentResp == null) {
        // Fallback demo data if student profile isn't fully set up yet
        return StudentStats(
          attendancePercentage: 1.0, 
          cgpa: 0.0,
          nextClassName: 'Awaiting Schedule',
          nextClassTime: '',
          recentAnnouncementTitle: 'Welcome to the portal!',
        );
      }
      
      final studentId = studentResp['id'];
      
      // Get attendance percent
      final attendanceTotal = await _supabase.from('attendance').select('id').eq('student_id', studentId);
      final attendancePresent = await _supabase.from('attendance').select('id').eq('student_id', studentId).eq('status', 'present');
      final totalA = (attendanceTotal as List).length;
      final presentA = (attendancePresent as List).length;
      final attPct = totalA == 0 ? 1.0 : presentA / totalA;

      // Get CGPA
      final gradesList = await _supabase.from('grades').select('score, max_score').eq('student_id', studentId);
      double cgpa = 0.0;
      if ((gradesList as List).isNotEmpty) {
        double totalPercent = 0;
        for (final g in gradesList) {
           final double s = double.tryParse(g['score'].toString()) ?? 0;
           final double m = double.tryParse(g['max_score'].toString()) ?? 100;
           totalPercent += (m > 0) ? (s / m) : 0;
        }
        cgpa = (totalPercent / gradesList.length) * 4.0;
      }

      // Next class
      final classSch = await _supabase.from('class_schedules').select('start_time, subjects!inner(name)').limit(1).maybeSingle();
      
      // Announcement
      final ann = await _supabase.from('announcements').select('title').order('created_at', ascending: false).limit(1).maybeSingle();

      return StudentStats(
        attendancePercentage: attPct, 
        cgpa: double.parse(cgpa.toStringAsFixed(2)),
        nextClassName: classSch != null ? classSch['subjects']['name'] : 'No Classes Scheduled',
        nextClassTime: classSch != null ? classSch['start_time'].toString().substring(0, 5) : '',
        recentAnnouncementTitle: ann != null ? ann['title'] : 'No new announcements',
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
